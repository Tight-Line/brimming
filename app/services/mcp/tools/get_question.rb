# frozen_string_literal: true

module Mcp
  module Tools
    # Fetch a complete Question with all its Answers and comments
    class GetQuestion < Base
      class << self
        def tool_name
          "get_question"
        end

        def description
          "Fetch a complete Question with all its Answers and comments. Use this after finding " \
            "a relevant question via search or retrieve to get the full discussion thread including " \
            "the accepted answer if one exists."
        end

        def input_schema
          {
            type: "object",
            properties: {
              slug: {
                type: "string",
                description: "Question slug"
              }
            },
            required: [ "slug" ]
          }
        end
      end

      def call
        slug = arguments[:slug]
        raise ToolError, "Slug is required" if slug.blank?

        question = Question.includes(
          :user, :space, :tags,
          answers: [ :user, comments: :user ],
          comments: :user
        ).find_by(slug: slug)

        raise ToolError, "Question not found: #{slug}" unless question

        path = "/questions/#{question.slug}"

        {
          question: {
            id: question.id,
            slug: question.slug,
            title: question.title,
            body: plain_text(question.body),
            path: path,
            url: full_url(path),
            vote_score: question.vote_score,
            views_count: question.views_count,
            created_at: question.created_at.iso8601,
            updated_at: question.updated_at.iso8601,
            author: format_author(question.user),
            space: format_space(question.space),
            tags: question.tags.pluck(:name)
          },
          answers: question.answers.order(vote_score: :desc).map { |a| format_answer(a) },
          comments: question.comments.order(:created_at).map { |c| format_comment(c) }
        }
      end

      private

      def format_answer(answer)
        {
          id: answer.id,
          body: plain_text(answer.body),
          vote_score: answer.vote_score,
          is_accepted: answer.is_correct,
          created_at: answer.created_at.iso8601,
          author: format_author(answer.user),
          comments: answer.comments.order(:created_at).map { |c| format_comment(c) }
        }
      end

      def format_comment(comment)
        {
          id: comment.id,
          body: comment.body,
          created_at: comment.created_at.iso8601,
          author: format_author(comment.user)
        }
      end
    end
  end
end
