# frozen_string_literal: true

module Admin
  class McpSettingsController < BaseController
    def show
      @organization_name = McpSetting.organization_name
      @server_description = McpSetting.custom_server_description
    end

    def update
      McpSetting.organization_name = params[:organization_name]
      McpSetting.custom_server_description = params[:server_description]

      redirect_to admin_mcp_settings_path, notice: "MCP settings updated successfully."
    end
  end
end
