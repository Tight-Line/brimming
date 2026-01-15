# frozen_string_literal: true

module Mcp
  module Tools
    # List popular tags in the knowledge base
    class ListTags < Base
      class << self
        def tool_name
          "list_tags"
        end

        def description
          "List popular tags in the knowledge base, optionally filtered by space. Use this to " \
            "discover what topics are well-covered and to help users narrow their searches. " \
            "IMPORTANT: By default, shows only tags from the user's subscribed spaces. " \
            "Use all_spaces: true to see everything."
        end

        def input_schema
          {
            type: "object",
            properties: {
              all_spaces: {
                type: "boolean",
                description: "Show all spaces instead of just subscribed spaces (default: false)"
              },
              space_ids: {
                type: "array",
                items: { type: "integer" },
                description: "Specific space IDs to filter (overrides subscription filter)"
              },
              limit: {
                type: "integer",
                description: "Max tags to return (default: 50)"
              }
            },
            required: []
          }
        end
      end

      def call
        limit = [ arguments[:limit] || 50, 100 ].min

        tags_query = Tag.joins(:questions)
                        .group(:id, :name)
                        .select("tags.id, tags.name, COUNT(question_tags.question_id) as question_count")
                        .order("question_count DESC")
                        .limit(limit)

        # Apply space filtering based on subscription
        space_ids = resolve_space_ids
        tags_query = tags_query.where(questions: { space_id: space_ids }) if space_ids.present?

        tags = tags_query.map do |tag|
          {
            name: tag.name,
            question_count: tag.question_count
          }
        end

        { tags: tags }
      end
    end
  end
end
