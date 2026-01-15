# frozen_string_literal: true

module Mcp
  # Dispatches JSON-RPC messages to appropriate handlers
  #
  # Handles MCP protocol methods:
  # - initialize: Protocol handshake
  # - notifications/initialized: Client ready notification
  # - ping: Health check
  # - tools/list: List available tools
  # - tools/call: Execute a tool
  class Dispatcher
    class InvalidRequestError < StandardError
      attr_reader :request_id
      def initialize(message, request_id: nil)
        super(message)
        @request_id = request_id
      end
    end

    class MethodNotFoundError < StandardError
      attr_reader :request_id
      def initialize(message, request_id: nil)
        super(message)
        @request_id = request_id
      end
    end

    class InvalidParamsError < StandardError
      attr_reader :request_id
      def initialize(message, request_id: nil)
        super(message)
        @request_id = request_id
      end
    end

    PROTOCOL_VERSION = "2025-06-18"
    SERVER_NAME = "brimming"
    SERVER_VERSION = "1.0.0"
    SESSION_TTL = 1.hour

    class << self
      def call(message, session_id: nil, current_user: nil)
        new(message, session_id: session_id, current_user: current_user).call
      end

      # Validate that a session belongs to the given user
      # Returns true if valid, false if session doesn't exist or belongs to different user
      # Also refreshes the session TTL on successful validation (sliding expiration)
      def valid_session?(session_id, user)
        return false if session_id.blank? || user.nil?

        cache_key = session_cache_key(session_id)
        stored_user_id = Rails.cache.read(cache_key)
        return false unless stored_user_id == user.id

        # Refresh TTL on each valid access (sliding expiration)
        Rails.cache.write(cache_key, user.id, expires_in: SESSION_TTL)
        true
      end

      def session_cache_key(session_id)
        "mcp_session:#{session_id}"
      end
    end

    def initialize(message, session_id: nil, current_user: nil)
      @message = message
      @session_id = session_id
      @current_user = current_user
      validate_message!
    end

    def call
      method = @message["method"]
      id = @message["id"]
      params = @message["params"] || {}

      case method
      when "initialize"
        handle_initialize(id, params)
      when "notifications/initialized"
        handle_initialized_notification
      when "ping"
        handle_ping(id)
      when "tools/list"
        handle_tools_list(id, params)
      when "tools/call"
        handle_tools_call(id, params)
      else
        raise MethodNotFoundError.new("Method not found: #{method}", request_id: id)
      end
    end

    private

    def validate_message!
      raise InvalidRequestError.new("Invalid JSON-RPC version") unless @message["jsonrpc"] == "2.0"
      raise InvalidRequestError.new("Missing method") unless @message["method"].present?
    end

    def handle_initialize(id, params)
      client_version = params["protocolVersion"]
      client_info = params["clientInfo"] || {}

      Rails.logger.info("MCP: Client #{client_info['name']} connecting with protocol #{client_version}")

      # Generate new session ID and bind it to the current user
      new_session_id = SecureRandom.uuid
      if @current_user
        Rails.cache.write(
          self.class.session_cache_key(new_session_id),
          @current_user.id,
          expires_in: SESSION_TTL
        )
      end

      {
        session_id: new_session_id,
        response: {
          jsonrpc: "2.0",
          id: id,
          result: {
            protocolVersion: PROTOCOL_VERSION,
            capabilities: {
              tools: { listChanged: false }
            },
            serverInfo: {
              name: SERVER_NAME,
              title: McpSetting.server_title,
              version: SERVER_VERSION
            },
            instructions: McpSetting.server_description
          }
        }
      }
    end

    def handle_initialized_notification
      Rails.logger.info("MCP: Client initialized, session #{@session_id}")
      # Notifications don't have responses
      { response: nil }
    end

    def handle_ping(id)
      {
        response: {
          jsonrpc: "2.0",
          id: id,
          result: {}
        }
      }
    end

    def handle_tools_list(id, params)
      # Support pagination via cursor (not implemented yet)
      tools = ToolRegistry.all_tools

      {
        response: {
          jsonrpc: "2.0",
          id: id,
          result: {
            tools: tools
          }
        }
      }
    end

    def handle_tools_call(id, params)
      tool_name = params["name"]
      arguments = params["arguments"] || {}

      raise InvalidParamsError.new("Missing tool name", request_id: id) unless tool_name.present?

      tool_class = ToolRegistry.find(tool_name)
      raise MethodNotFoundError.new("Unknown tool: #{tool_name}", request_id: id) unless tool_class

      begin
        result = tool_class.call(arguments, current_user: @current_user)
        {
          response: {
            jsonrpc: "2.0",
            id: id,
            result: {
              content: [
                { type: "text", text: result.to_json }
              ],
              isError: false
            }
          }
        }
      rescue Mcp::Tools::ToolError => e
        {
          response: {
            jsonrpc: "2.0",
            id: id,
            result: {
              content: [
                { type: "text", text: e.message }
              ],
              isError: true
            }
          }
        }
      end
    end
  end
end
