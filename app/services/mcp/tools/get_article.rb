# frozen_string_literal: true

module Mcp
  module Tools
    # Fetch a complete Article with full content
    class GetArticle < Base
      class << self
        def tool_name
          "get_article"
        end

        def description
          "Fetch a complete Article with full content. Use this after finding a relevant article " \
            "via search or retrieve to read the entire document."
        end

        def input_schema
          {
            type: "object",
            properties: {
              slug: {
                type: "string",
                description: "Article slug"
              }
            },
            required: [ "slug" ]
          }
        end
      end

      def call
        slug = arguments[:slug]
        raise ToolError, "Slug is required" if slug.blank?

        article = Article.includes(:user, :spaces).find_by(slug: slug)

        raise ToolError, "Article not found: #{slug}" unless article

        path = "/articles/#{article.slug}"

        {
          article: {
            id: article.id,
            slug: article.slug,
            title: article.title,
            body: plain_text(article.body),
            path: path,
            url: full_url(path),
            content_type: article.content_type,
            vote_score: article.vote_score,
            created_at: article.created_at.iso8601,
            updated_at: article.updated_at.iso8601,
            author: format_author(article.user),
            spaces: article.spaces.map { |s| format_space(s) },
            source_url: article.source_url
          }
        }
      end
    end
  end
end
