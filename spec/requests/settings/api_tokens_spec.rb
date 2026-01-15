# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Settings::ApiTokens" do
  let(:user) { create(:user) }

  before { sign_in user }

  describe "GET /settings/api_tokens" do
    it "lists user's API tokens" do
      token1 = create(:api_token, user: user, name: "My Token")
      token2 = create(:api_token, user: user, name: "Another Token")
      other_user_token = create(:api_token, name: "Not Mine")

      get settings_api_tokens_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("My Token")
      expect(response.body).to include("Another Token")
      expect(response.body).not_to include("Not Mine")
    end

    it "requires authentication" do
      sign_out user
      get settings_api_tokens_path
      expect(response).to redirect_to(new_user_session_path)
    end
  end

  describe "POST /settings/api_tokens" do
    it "creates a new API token" do
      expect {
        post settings_api_tokens_path, params: { api_token: { name: "Claude Desktop" } }
      }.to change(user.api_tokens, :count).by(1)

      expect(response).to redirect_to(settings_api_tokens_path)
      expect(flash[:notice]).to include("created")
      expect(flash[:new_token]).to be_present
    end

    it "creates token with expiration date" do
      expires = 30.days.from_now.to_date

      post settings_api_tokens_path, params: {
        api_token: { name: "Temp Token", expires_at: expires }
      }

      token = user.api_tokens.last
      expect(token.expires_at.to_date).to eq(expires)
    end

    it "requires a name" do
      post settings_api_tokens_path, params: { api_token: { name: "" } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(user.api_tokens.count).to eq(0)
    end
  end

  describe "DELETE /settings/api_tokens/:id" do
    it "revokes the user's token" do
      token = create(:api_token, user: user)

      expect {
        delete settings_api_token_path(token)
      }.to change(user.api_tokens, :count).by(-1)

      expect(response).to redirect_to(settings_api_tokens_path)
      expect(flash[:notice]).to include("revoked")
    end

    it "cannot revoke another user's token" do
      other_token = create(:api_token)

      delete settings_api_token_path(other_token)

      # The controller scopes to current_user, so this should 404
      expect(response).to have_http_status(:not_found)
    end
  end
end
