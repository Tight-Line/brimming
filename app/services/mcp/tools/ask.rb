# frozen_string_literal: true

module Mcp
  module Tools
    # Ask a question and get a synthesized answer from the knowledge base
    class Ask < Base
      class << self
        def tool_name
          "ask"
        end

        def description
          "Ask a question and get a synthesized answer from the knowledge base. The server's LLM " \
            "generates the answer using RAG. If no relevant content exists, the response will be marked " \
            "with 'from_knowledge_base: false' (general knowledge). IMPORTANT: By default, searches only " \
            "the user's subscribed spaces. Use all_spaces: true to search everything. Preserve the " \
            "from_knowledge_base distinction when presenting answers to users."
        end

        def input_schema
          {
            type: "object",
            properties: {
              question: {
                type: "string",
                description: "Natural language question"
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
              include_sources: {
                type: "boolean",
                description: "Include source citations (default: true)"
              },
              chunk_limit: {
                type: "integer",
                description: "Max chunks for context (default: space/global setting)"
              }
            },
            required: [ "question" ]
          }
        end
      end

      def call
        question = arguments[:question]
        include_sources = arguments.fetch(:include_sources, true)
        chunk_limit = arguments[:chunk_limit]

        raise ToolError, "Question is required" if question.blank?

        unless LlmProvider.available?
          raise ToolError, "No LLM provider configured. Configure one at /admin/llm_providers"
        end

        result = ::Search::AiAnswerService.call(
          query: question,
          space_ids: resolve_space_ids,
          chunk_limit: chunk_limit
        )

        sources = if include_sources && result.sources.present?
          result.sources.map do |source|
            source_space = find_space_for_source(source)
            path = source[:type] == "Question" ? "/questions/#{source[:slug]}" : "/articles/#{source[:slug]}"

            {
              number: source[:number],
              type: source[:type],
              id: source[:id],
              slug: source[:slug],
              title: source[:title],
              path: path,
              url: full_url(path),
              excerpt: source[:excerpt],
              space: source_space ? format_space(source_space) : nil
            }
          end
        else
          []
        end

        {
          answer: result.answer,
          sources: sources,
          from_knowledge_base: result.from_knowledge_base,
          chunks_used: result.chunks_used,
          llm_provider: LlmProvider.default_provider&.provider_type
        }
      end

      private

      def find_space_for_source(source)
        case source[:type]
        when "Question"
          Question.find_by(id: source[:id])&.space
        when "Article"
          Article.find_by(id: source[:id])&.spaces&.first
        end
      end
    end
  end
end
