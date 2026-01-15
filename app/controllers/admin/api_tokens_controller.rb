# frozen_string_literal: true

module Admin
  class ApiTokensController < BaseController
    before_action :set_token, only: :destroy

    def index
      @tokens = ApiToken.includes(:user).order(created_at: :desc)
    end

    def destroy
      user = @token.user
      @token.destroy
      redirect_to admin_api_tokens_path, notice: "Token '#{@token.name}' for #{user.display_name} has been revoked."
    end

    private

    def set_token
      @token = ApiToken.find(params[:id])
    end
  end
end
