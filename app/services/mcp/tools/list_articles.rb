# frozen_string_literal: true

module Mcp
  module Tools
    # Browse Articles with filtering by space or content type
    class ListArticles < Base
      VALID_SORTS = %w[newest oldest votes].freeze
      VALID_CONTENT_TYPES = %w[markdown html pdf docx xlsx txt webpage].freeze
      MAX_PER_PAGE = 50

      class << self
        def tool_name
          "list_articles"
        end

        def description
          "Browse Articles with filtering by space or content type. Use this for exploration " \
            "when the user wants to see available documentation rather than searching for " \
            "specific content. Returns metadata only - use get_article for full content. " \
            "IMPORTANT: By default, shows only articles from the user's subscribed spaces. " \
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
              content_type: {
                type: "string",
                enum: VALID_CONTENT_TYPES,
                description: "Filter by content type: markdown, html, pdf, docx, xlsx, txt, webpage"
              },
              sort: {
                type: "string",
                enum: VALID_SORTS,
                description: "Sort order: newest, oldest, votes (default: newest)"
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
        content_type = arguments[:content_type]
        sort = arguments[:sort] || "newest"
        page = [ arguments[:page] || 1, 1 ].max
        per_page = [ arguments[:per_page] || 20, MAX_PER_PAGE ].min

        raise ToolError, "Invalid sort: #{sort}" unless VALID_SORTS.include?(sort)
        if content_type.present? && !VALID_CONTENT_TYPES.include?(content_type)
          raise ToolError, "Invalid content_type: #{content_type}"
        end

        articles = Article.includes(:user, :spaces).where(deleted_at: nil)

        # Apply space filtering based on subscription
        space_ids = resolve_space_ids
        if space_ids.present?
          articles = articles.joins(:article_spaces).where(article_spaces: { space_id: space_ids })
        end

        if content_type.present?
          articles = articles.where(content_type: content_type)
        end

        articles = apply_sort(articles, sort)

        total = articles.count
        total_pages = (total.to_f / per_page).ceil
        offset = (page - 1) * per_page

        articles = articles.offset(offset).limit(per_page)

        results = articles.map { |a| format_article_metadata(a) }

        {
          articles: results,
          total: total,
          page: page,
          per_page: per_page,
          total_pages: total_pages
        }
      end

      private

      def apply_sort(articles, sort)
        case sort
        when "newest"
          articles.order(created_at: :desc)
        when "oldest"
          articles.order(created_at: :asc)
        when "votes"
          articles.order(vote_score: :desc, created_at: :desc)
        else
          articles.order(created_at: :desc)
        end
      end
    end
  end
end
