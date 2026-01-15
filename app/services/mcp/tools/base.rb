# frozen_string_literal: true

module Mcp
  module Tools
    # Base class for MCP tools
    #
    # Subclasses must implement:
    # - self.tool_name: String identifier for the tool
    # - self.description: Human-readable description for AI clients
    # - self.input_schema: JSON Schema for parameters
    # - call(arguments): Execute the tool and return result hash
    class Base
      class << self
        def tool_name
          raise NotImplementedError
        end

        def description
          raise NotImplementedError
        end

        def input_schema
          raise NotImplementedError
        end

        def definition
          {
            name: tool_name,
            description: description,
            inputSchema: input_schema
          }
        end

        def call(arguments, current_user: nil)
          new(arguments, current_user: current_user).call
        end
      end

      def initialize(arguments, current_user: nil)
        @arguments = arguments.with_indifferent_access
        @current_user = current_user
      end

      def call
        raise NotImplementedError
      end

      private

      attr_reader :arguments, :current_user

      # Helper to build full URL from path
      def full_url(path)
        base_url = ENV.fetch("BRIMMING_BASE_URL") do
          options = Rails.application.routes.default_url_options
          host = options[:host] || "localhost"
          port = options[:port]
          protocol = options[:protocol] || "http"
          port_str = port ? ":#{port}" : ""
          "#{protocol}://#{host}#{port_str}"
        end
        "#{base_url}#{path}"
      end

      # Format a space for API response
      def format_space(space)
        {
          id: space.id,
          slug: space.slug,
          name: space.name,
          description: space.description
        }
      end

      # Format an author for API response
      def format_author(user)
        {
          username: user.username,
          display_name: user.display_name || user.full_name || user.username
        }
      end

      # Format a question for API response (metadata only)
      def format_question_metadata(question)
        path = "/questions/#{question.slug}"
        {
          type: "Question",
          id: question.id,
          slug: question.slug,
          title: question.title,
          excerpt: plain_text(question.body).truncate(200),
          path: path,
          url: full_url(path),
          vote_score: question.vote_score,
          answer_count: question.answers.count,
          has_accepted_answer: question.has_correct_answer?,
          created_at: question.created_at.iso8601,
          author: format_author(question.user),
          space: format_space(question.space),
          tags: question.tags.pluck(:name)
        }
      end

      # Format an article for API response (metadata only)
      def format_article_metadata(article)
        path = "/articles/#{article.slug}"
        {
          type: "Article",
          id: article.id,
          slug: article.slug,
          title: article.title,
          excerpt: plain_text(article.body).truncate(200),
          path: path,
          url: full_url(path),
          content_type: article.content_type,
          vote_score: article.vote_score,
          created_at: article.created_at.iso8601,
          author: format_author(article.user),
          spaces: article.spaces.map { |s| format_space(s) }
        }
      end

      # Extract plain text from a field (handles both ActionText and plain strings)
      def plain_text(value)
        return "" if value.blank?
        return value.to_plain_text if value.respond_to?(:to_plain_text)

        value.to_s
      end

      # Resolve space IDs based on arguments and user subscription.
      # Priority: explicit space_ids > subscribed spaces (unless all_spaces)
      # Returns nil if searching all spaces, array of IDs otherwise.
      def resolve_space_ids
        # all_spaces: true means search everything
        return nil if arguments[:all_spaces] == true

        # Explicit space_ids takes precedence
        return arguments[:space_ids] if arguments[:space_ids].present?

        # Default to user's subscribed spaces
        subscribed_ids = current_user&.all_subscribed_spaces&.pluck(:id)

        # If user has no subscriptions, search all (better UX than empty results)
        subscribed_ids.presence
      end

      # Returns the user's subscribed space IDs
      def subscribed_space_ids
        current_user&.all_subscribed_spaces&.pluck(:id) || []
      end
    end

    # Error raised by tools for user-facing error messages
    class ToolError < StandardError; end
  end
end
