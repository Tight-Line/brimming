# frozen_string_literal: true

module Mcp
  # Registry of available MCP tools
  #
  # Tools are discovered automatically from app/services/mcp/tools/
  class ToolRegistry
    class << self
      def all_tools
        tool_classes.map(&:definition)
      end

      def find(name)
        tool_classes.find { |t| t.tool_name == name }
      end

      private

      def tool_classes
        @tool_classes ||= [
          Tools::ListSpaces,
          Tools::Retrieve,
          Tools::Ask,
          Tools::Search,
          Tools::GetQuestion,
          Tools::GetArticle,
          Tools::ListTags,
          Tools::ListQuestions,
          Tools::ListArticles
        ]
      end
    end
  end
end
