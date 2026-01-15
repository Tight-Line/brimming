# frozen_string_literal: true

# MCP (Model Context Protocol) Controller
# Implements Streamable HTTP transport (spec version 2025-06-18)
#
# Supports:
# - POST: JSON-RPC messages (initialize, tools/list, tools/call, ping)
# - GET: SSE stream for server-to-client notifications (optional)
# - DELETE: Session termination
#
# Authentication:
# - Bearer token via Authorization header (API tokens from user settings)
# - Token determines which user's permissions apply to all requests
#
# @see https://modelcontextprotocol.io/specification/2025-06-18/basic/transports
class McpController < ApplicationController
  include ActionController::Live

  skip_before_action :verify_authenticity_token
  before_action :validate_origin
  before_action :authenticate_api_token
  before_action :validate_protocol_version, only: :handle
  before_action :validate_session, only: :handle, unless: -> { initializing? }

  PROTOCOL_VERSION = "2025-06-18"
  SERVER_NAME = "brimming"
  SERVER_VERSION = "1.0.0"

  def handle
    case request.method
    when "POST"
      handle_post
    when "GET"
      handle_get
    when "DELETE"
      handle_delete
    end
  end

  private

  # Handle POST requests (JSON-RPC messages)
  def handle_post
    body = JSON.parse(request.body.read)
    result = Mcp::Dispatcher.call(body, session_id: mcp_session_id, current_user: @mcp_user)

    if result[:stream]
      stream_sse_response(result[:messages])
    else
      render_json_response(result)
    end
  rescue JSON::ParserError => e
    render_jsonrpc_error(-32700, "Parse error: #{e.message}")
  rescue Mcp::Dispatcher::InvalidRequestError => e
    render_jsonrpc_error(-32600, e.message, id: e.request_id)
  rescue Mcp::Dispatcher::MethodNotFoundError => e
    render_jsonrpc_error(-32601, e.message, id: e.request_id)
  rescue Mcp::Dispatcher::InvalidParamsError => e
    render_jsonrpc_error(-32602, e.message, id: e.request_id)
  rescue StandardError => e
    Rails.logger.error("MCP error: #{e.message}\n#{e.backtrace.first(10).join("\n")}")
    render_jsonrpc_error(-32603, "Internal error", id: body&.dig("id"))
  end

  # Handle GET requests (open SSE stream for server-to-client messages)
  def handle_get
    unless accepts_event_stream?
      render json: { error: "Must accept text/event-stream" }, status: :not_acceptable
      return
    end

    response.headers["Content-Type"] = "text/event-stream"
    response.headers["Cache-Control"] = "no-cache"
    response.headers["Connection"] = "keep-alive"
    response.headers["X-Accel-Buffering"] = "no"

    sse = SSE.new(response.stream, event: "message")

    # Keep connection alive with periodic pings
    # In a full implementation, this would also deliver server-initiated messages
    loop do
      sse.write({ jsonrpc: "2.0", method: "notifications/ping" })
      sleep 30
    end
  rescue ActionController::Live::ClientDisconnected
    # Client disconnected, clean up
  ensure
    response.stream.close
  end

  # Handle DELETE requests (session termination)
  def handle_delete
    # In a full implementation, we'd clean up session state
    head :no_content
  end

  def stream_sse_response(messages)
    response.headers["Content-Type"] = "text/event-stream"
    response.headers["Cache-Control"] = "no-cache"
    response.headers["X-Accel-Buffering"] = "no"

    sse = SSE.new(response.stream, event: "message")

    messages.each do |msg|
      sse.write(msg)
    end
  ensure
    response.stream.close
  end

  def render_json_response(result)
    response.headers["Mcp-Session-Id"] = result[:session_id] if result[:session_id]
    render json: result[:response], status: :ok
  end

  def render_jsonrpc_error(code, message, id: nil)
    render json: {
      jsonrpc: "2.0",
      id: id,
      error: { code: code, message: message }
    }, status: :ok # JSON-RPC errors use 200 status
  end

  def authenticate_api_token
    auth_header = request.headers["Authorization"]

    unless auth_header.present? && auth_header.start_with?("Bearer ")
      render json: { error: "Missing or invalid Authorization header. Use: Bearer YOUR_TOKEN" }, status: :unauthorized
      return
    end

    token_value = auth_header.sub("Bearer ", "")
    api_token = ApiToken.active.find_by(token: token_value)

    unless api_token
      render json: { error: "Invalid or expired API token" }, status: :unauthorized
      return
    end

    api_token.touch_last_used!
    @mcp_user = api_token.user
  end

  def validate_origin
    # Protect against DNS rebinding attacks
    origin = request.headers["Origin"]
    return if origin.blank?

    allowed_origins = [
      request.host,
      "localhost",
      "127.0.0.1"
    ]

    uri = URI.parse(origin) rescue nil
    return if uri && allowed_origins.include?(uri.host)

    render json: { error: "Invalid origin" }, status: :forbidden
  end

  def validate_protocol_version
    version = request.headers["MCP-Protocol-Version"]
    return if version.blank? # Allow missing version for backwards compatibility

    unless version == PROTOCOL_VERSION
      render json: {
        error: "Unsupported protocol version. Server supports: #{PROTOCOL_VERSION}"
      }, status: :bad_request
    end
  end

  def validate_session
    unless mcp_session_id.present?
      render json: { error: "Missing Mcp-Session-Id header" }, status: :bad_request
      return
    end

    unless Mcp::Dispatcher.valid_session?(mcp_session_id, @mcp_user)
      render json: { error: "Invalid session" }, status: :forbidden
    end
  end

  def mcp_session_id
    request.headers["Mcp-Session-Id"]
  end

  def initializing?
    return false unless request.post?

    body = request.body.read
    request.body.rewind
    parsed = JSON.parse(body) rescue nil
    parsed&.dig("method") == "initialize"
  end

  def accepts_event_stream?
    accept = request.headers["Accept"] || ""
    accept.include?("text/event-stream")
  end

  # Simple SSE writer
  class SSE
    def initialize(stream, options = {})
      @stream = stream
      @event = options[:event]
    end

    def write(data, options = {})
      event = options[:event] || @event
      id = options[:id]

      @stream.write("id: #{id}\n") if id
      @stream.write("event: #{event}\n") if event
      @stream.write("data: #{data.to_json}\n\n")
    end

    def close
      @stream.close
    end
  end
end
