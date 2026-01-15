# frozen_string_literal: true

module Mcp
  module Tools
    # List all knowledge base spaces (categories)
    class ListSpaces < Base
      class << self
        def tool_name
          "list_spaces"
        end

        def description
          "List all knowledge base spaces (categories). Each space contains Articles (documentation) " \
            "and Questions (with answers). Returns subscription status for each space - the user is " \
            "subscribed to specific spaces based on their preferences. IMPORTANT: By default, search " \
            "and retrieval tools only return results from the user's subscribed spaces. Use this tool " \
            "first to understand which spaces the user has access to and their subscription status. " \
            "If the user needs content from non-subscribed spaces, use the all_spaces parameter on " \
            "search tools, or specify space_ids explicitly."
        end

        def input_schema
          {
            type: "object",
            properties: {
              include_counts: {
                type: "boolean",
                description: "Include question and article counts for each space (default: false)"
              }
            },
            required: []
          }
        end
      end

      def call
        include_counts = arguments[:include_counts] || false
        subscribed_space_ids = current_user&.all_subscribed_spaces&.pluck(:id) || []

        spaces = Space.order(:name).map do |space|
          result = format_space(space)
          result[:subscribed] = subscribed_space_ids.include?(space.id)
          if include_counts
            result[:question_count] = space.questions.count
            result[:article_count] = space.articles.count
          end
          result
        end

        { spaces: spaces }
      end
    end
  end
end
