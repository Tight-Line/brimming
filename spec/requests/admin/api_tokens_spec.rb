# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Admin::ApiTokens" do
  let(:admin) { create(:user, role: :admin) }
  let(:regular_user) { create(:user) }

  describe "GET /admin/api_tokens" do
    context "as admin" do
      before { sign_in admin }

      it "lists all users' API tokens" do
        token1 = create(:api_token, name: "User Token")
        token2 = create(:api_token, user: admin, name: "Admin Token")

        get admin_api_tokens_path

        expect(response).to have_http_status(:ok)
        expect(response.body).to include("User Token")
        expect(response.body).to include("Admin Token")
      end

      it "shows token metadata" do
        token = create(:api_token, name: "Test Token", last_used_at: 1.hour.ago)

        get admin_api_tokens_path

        expect(response.body).to include("Test Token")
        expect(response.body).to include(token.user.display_name)
      end

      it "shows expired badge for expired tokens" do
        create(:api_token, :expired, name: "Old Token")

        get admin_api_tokens_path

        expect(response.body).to include("Expired")
      end
    end

    context "as regular user" do
      before { sign_in regular_user }

      it "redirects to root" do
        get admin_api_tokens_path
        expect(response).to redirect_to(root_path)
      end
    end

    context "when not authenticated" do
      it "redirects to root" do
        get admin_api_tokens_path
        # Admin::BaseController redirects non-admins (including unauthenticated) to root
        expect(response).to redirect_to(root_path)
      end
    end
  end

  describe "DELETE /admin/api_tokens/:id" do
    before { sign_in admin }

    it "revokes any user's token" do
      user = create(:user)
      token = create(:api_token, user: user, name: "User Token")

      expect {
        delete admin_api_token_path(token)
      }.to change(ApiToken, :count).by(-1)

      expect(response).to redirect_to(admin_api_tokens_path)
      expect(flash[:notice]).to include("revoked")
    end
  end
end
