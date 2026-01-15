# frozen_string_literal: true

module Mcp
  module Tools
    # Semantic search for relevant content chunks (RAG retrieval)
    class Retrieve < Base
      class << self
        def tool_name
          "retrieve"
        end

        def description
          "Semantic search for relevant content chunks (RAG retrieval). Returns raw text excerpts " \
            "from Articles and Questions with source citations and space information. Use this when " \
            "you want to gather context and synthesize your own answer. IMPORTANT: By default, searches " \
            "only the user's subscribed spaces. Use all_spaces: true to search everything, or specify " \
            "space_ids explicitly. Always indicate which space each result came from."
        end

        def input_schema
          {
            type: "object",
            properties: {
              query: {
                type: "string",
                description: "Natural language search query"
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
              types: {
                type: "array",
                items: { type: "string", enum: %w[Question Article] },
                description: "Content types to search (default: both)"
              },
              limit: {
                type: "integer",
                description: "Max results (default: 10, max: 50)"
              },
              similarity_threshold: {
                type: "number",
                description: "Override default similarity threshold (0.0-1.0)"
              }
            },
            required: [ "query" ]
          }
        end
      end

      def call
        query = arguments[:query]
        types = arguments[:types] || %w[Question Article]
        limit = [ arguments[:limit] || 10, 50 ].min
        similarity_threshold = arguments[:similarity_threshold]

        raise ToolError, "Query is required" if query.blank?

        unless EmbeddingService.available?
          raise ToolError, "No embedding provider configured. Configure one at /admin/embedding_providers"
        end

        service = ::Search::ChunkVectorQueryService.new(
          q: query,
          space_ids: resolve_space_ids,
          types: types,
          limit: limit,
          similarity_threshold: similarity_threshold
        )
        result = service.call

        results = result.hits.map do |hit|
          chunkable = hit.chunkable
          space = extract_space(chunkable)
          path = chunkable.is_a?(Question) ? "/questions/#{chunkable.slug}" : "/articles/#{chunkable.slug}"

          {
            chunk_id: hit.best_chunk.id,
            content: hit.best_chunk.content,
            similarity_score: hit.score.round(4),
            source: {
              type: chunkable.class.name,
              id: chunkable.id,
              slug: chunkable.slug,
              title: chunkable.title,
              path: path,
              url: full_url(path)
            },
            space: format_space(space),
            position: hit.best_chunk.position
          }
        end

        {
          results: results,
          total_found: result.total,
          similarity_threshold_used: result.similarity_threshold,
          embedding_provider: EmbeddingProvider.enabled.first&.provider_type
        }
      end

      private

      def extract_space(chunkable)
        case chunkable
        when Question
          chunkable.space
        when Article
          chunkable.spaces.first
        end
      end
    end
  end
end
