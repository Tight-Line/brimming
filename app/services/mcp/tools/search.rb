# frozen_string_literal: true

module Mcp
  module Tools
    # Hybrid search (semantic + keyword) for Questions and Articles
    class Search < Base
      VALID_SORTS = %w[relevance newest oldest votes activity].freeze
      MAX_PER_PAGE = 50

      class << self
        def tool_name
          "search"
        end

        def description
          "Hybrid search (semantic + keyword) for Questions and Articles. Returns result metadata " \
            "only (titles, vote scores, answer counts, authorship, space info) - NOT the actual content. " \
            "Use this to find relevant items, then call get_question or get_article to fetch full content. " \
            "IMPORTANT: By default, searches only the user's subscribed spaces. Use all_spaces: true to " \
            "search the entire knowledge base, or specify space_ids to search specific spaces."
        end

        def input_schema
          {
            type: "object",
            properties: {
              query: {
                type: "string",
                description: "Search query"
              },
              all_spaces: {
                type: "boolean",
                description: "Search all spaces instead of just subscribed spaces (default: false)"
              },
              space_ids: {
                type: "array",
                items: { type: "integer" },
                description: "Specific space IDs to search (overrides subscription filter)"
              },
              type: {
                type: "string",
                enum: %w[Question Article],
                description: "Filter to specific content type (default: both)"
              },
              sort: {
                type: "string",
                enum: VALID_SORTS,
                description: "Sort order: relevance, newest, oldest, votes, activity (default: relevance)"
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
            required: [ "query" ]
          }
        end
      end

      def call
        query = arguments[:query]
        type = arguments[:type]
        sort = arguments[:sort] || "relevance"
        page = [ arguments[:page] || 1, 1 ].max
        per_page = [ arguments[:per_page] || 20, MAX_PER_PAGE ].min

        raise ToolError, "Query is required" if query.blank?
        raise ToolError, "Invalid sort: #{sort}" unless VALID_SORTS.include?(sort)

        # Determine space filtering: explicit space_ids > space_id > subscribed spaces
        space_ids = resolve_space_ids

        service = ::Search::HybridQueryService.new(
          q: query,
          space_ids: space_ids,
          sort: sort,
          page: page,
          per_page: per_page
        )
        result = service.call

        results = result.hits.filter_map do |hit|
          source = hit.source
          next if type && source["type"] != type

          format_hit(source)
        end

        {
          results: results,
          total: result.total,
          page: result.page,
          per_page: result.per_page,
          total_pages: result.total_pages,
          search_mode: result.search_mode.to_s
        }
      end

      private

      def format_hit(source)
        if source["type"] == "question"
          format_question_hit(source)
        else
          format_article_hit(source)
        end
      end

      def format_question_hit(source)
        q = source["question"]
        path = "/questions/#{q['slug']}"

        {
          type: "Question",
          id: q["id"],
          slug: q["slug"],
          title: q["title"],
          excerpt: q["body"].to_s.truncate(200),
          path: path,
          url: full_url(path),
          vote_score: q["vote_score"],
          answer_count: source["answer_count"],
          has_accepted_answer: q["has_correct_answer"],
          created_at: q["created_at"],
          author: {
            username: source.dig("author", "username"),
            display_name: source.dig("author", "display_name")
          },
          space: {
            id: source.dig("space", "id"),
            slug: source.dig("space", "slug"),
            name: source.dig("space", "name"),
            description: Space.find_by(id: source.dig("space", "id"))&.description
          },
          tags: source["tags"] || []
        }
      end

      def format_article_hit(source)
        a = source["article"]
        path = "/articles/#{a['slug']}"

        # Get the primary space (first in the list)
        primary_space = source["spaces"]&.first || source["space"]

        {
          type: "Article",
          id: a["id"],
          slug: a["slug"],
          title: a["title"],
          excerpt: a["body"].to_s.truncate(200),
          path: path,
          url: full_url(path),
          vote_score: a["vote_score"] || 0,
          created_at: a["created_at"],
          author: {
            username: source.dig("author", "username"),
            display_name: source.dig("author", "display_name")
          },
          space: primary_space ? {
            id: primary_space["id"],
            slug: primary_space["slug"],
            name: primary_space["name"],
            description: Space.find_by(id: primary_space["id"])&.description
          } : nil,
          spaces: (source["spaces"] || []).map do |s|
            {
              id: s["id"],
              slug: s["slug"],
              name: s["name"],
              description: Space.find_by(id: s["id"])&.description
            }
          end
        }
      end
    end
  end
end
