# frozen_string_literal: true

module Mcp
  module Tools
    # Browse Questions with filtering by space, tag, or answered status
    class ListQuestions < Base
      VALID_SORTS = %w[newest oldest votes activity].freeze
      MAX_PER_PAGE = 50

      class << self
        def tool_name
          "list_questions"
        end

        def description
          "Browse Questions with filtering by space, tag, or answered status. Use this for " \
            "exploration when the user wants to see what questions exist rather than searching " \
            "for specific content. Returns metadata only - use get_question for full content. " \
            "IMPORTANT: By default, shows only questions from the user's subscribed spaces. " \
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
              tag: {
                type: "string",
                description: "Filter by tag name"
              },
              unanswered: {
                type: "boolean",
                description: "Only show unanswered questions (default: false)"
              },
              sort: {
                type: "string",
                enum: VALID_SORTS,
                description: "Sort order: newest, oldest, votes, activity (default: newest)"
              },
              page: {
                type: "integer",
                description: "Page number (default: 1)"
              },
              per_page: {
                type: "integer",
                description: "Results per page (default: 20, max: 50)"
              }
            },
            required: []
          }
        end
      end

      def call
        tag_name = arguments[:tag]
        unanswered = arguments[:unanswered] || false
        sort = arguments[:sort] || "newest"
        page = [ arguments[:page] || 1, 1 ].max
        per_page = [ arguments[:per_page] || 20, MAX_PER_PAGE ].min

        raise ToolError, "Invalid sort: #{sort}" unless VALID_SORTS.include?(sort)

        questions = Question.includes(:user, :space, :tags, :answers)

        # Apply space filtering based on subscription
        space_ids = resolve_space_ids
        questions = questions.where(space_id: space_ids) if space_ids.present?

        if tag_name.present?
          questions = questions.joins(:tags).where(tags: { name: tag_name })
        end

        if unanswered
          questions = questions.left_joins(:answers).where(answers: { id: nil })
        end

        questions = apply_sort(questions, sort)

        total = questions.count
        total_pages = (total.to_f / per_page).ceil
        offset = (page - 1) * per_page

        questions = questions.offset(offset).limit(per_page)

        results = questions.map { |q| format_question_metadata(q) }

        {
          results: results,
          total: total,
          page: page,
          per_page: per_page,
          total_pages: total_pages
        }
      end

      private

      def apply_sort(questions, sort)
        case sort
        when "newest"
          questions.order(created_at: :desc)
        when "oldest"
          questions.order(created_at: :asc)
        when "votes"
          questions.order(vote_score: :desc, created_at: :desc)
        when "activity"
          questions.order(updated_at: :desc)
        else
          questions.order(created_at: :desc)
        end
      end
    end
  end
end
