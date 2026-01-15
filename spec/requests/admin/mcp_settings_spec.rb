# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Admin::McpSettings", type: :request do
  let(:admin) { create(:user, :admin) }
  let(:regular_user) { create(:user) }

  describe "GET /admin/mcp_settings" do
    context "when not logged in" do
      it "redirects to root" do
        get admin_mcp_settings_path
        expect(response).to redirect_to(root_path)
      end
    end

    context "when logged in as regular user" do
      before { sign_in regular_user }

      it "redirects to root with alert" do
        get admin_mcp_settings_path
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq("You must be an admin to access this area.")
      end
    end

    context "when logged in as admin" do
      before { sign_in admin }

      it "returns http success" do
        get admin_mcp_settings_path
        expect(response).to have_http_status(:success)
      end

      it "displays MCP settings form" do
        get admin_mcp_settings_path
        expect(response.body).to include("MCP Settings")
        expect(response.body).to include("Server Identity")
      end

      it "displays the current organization_name value" do
        McpSetting.organization_name = "Acme Corp"
        get admin_mcp_settings_path
        expect(response.body).to include("Acme Corp")
      end

      it "displays the current server_description value" do
        McpSetting.custom_server_description = "Custom description text"
        get admin_mcp_settings_path
        expect(response.body).to include("Custom description text")
      end

      it "displays preview of server title and description" do
        McpSetting.organization_name = "Test Org"
        get admin_mcp_settings_path
        expect(response.body).to include("Test Org Knowledge Base")
        expect(response.body).to include("Knowledge base for Test Org")
      end
    end
  end

  describe "PATCH /admin/mcp_settings" do
    context "when not logged in" do
      it "redirects to root" do
        patch admin_mcp_settings_path, params: { organization_name: "New Org" }
        expect(response).to redirect_to(root_path)
      end
    end

    context "when logged in as regular user" do
      before { sign_in regular_user }

      it "redirects to root with alert" do
        patch admin_mcp_settings_path, params: { organization_name: "New Org" }
        expect(response).to redirect_to(root_path)
        expect(flash[:alert]).to eq("You must be an admin to access this area.")
      end
    end

    context "when logged in as admin" do
      before { sign_in admin }

      it "updates organization_name" do
        patch admin_mcp_settings_path, params: { organization_name: "Updated Corp" }

        expect(McpSetting.organization_name).to eq("Updated Corp")
      end

      it "updates server_description" do
        patch admin_mcp_settings_path, params: { server_description: "Custom MCP description" }

        expect(McpSetting.custom_server_description).to eq("Custom MCP description")
      end

      it "clears organization_name when blank" do
        McpSetting.organization_name = "Old Name"
        patch admin_mcp_settings_path, params: { organization_name: "" }

        expect(McpSetting.organization_name).to be_nil
      end

      it "clears server_description when blank" do
        McpSetting.custom_server_description = "Old description"
        patch admin_mcp_settings_path, params: { server_description: "" }

        expect(McpSetting.custom_server_description).to be_nil
      end

      it "redirects with success notice" do
        patch admin_mcp_settings_path, params: { organization_name: "Test" }

        expect(response).to redirect_to(admin_mcp_settings_path)
        expect(flash[:notice]).to include("MCP settings updated")
      end
    end
  end
end
