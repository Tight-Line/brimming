# frozen_string_literal: true

module Settings
  class ApiTokensController < ApplicationController
    before_action :authenticate_user!
    before_action :set_token, only: :destroy

    def index
      @tokens = current_user.api_tokens.order(created_at: :desc)
      @new_token = ApiToken.new
    end

    def create
      @token = current_user.api_tokens.build(token_params)

      if @token.save
        # Show the token once on creation - it won't be visible again
        flash[:new_token] = @token.token
        redirect_to settings_api_tokens_path, notice: "API token created successfully."
      else
        @tokens = current_user.api_tokens.order(created_at: :desc)
        @new_token = @token
        render :index, status: :unprocessable_entity
      end
    end

    def destroy
      @token.destroy
      redirect_to settings_api_tokens_path, notice: "API token revoked."
    end

    private

    def set_token
      @token = current_user.api_tokens.find(params[:id])
    end

    def token_params
      params.require(:api_token).permit(:name, :expires_at)
    end
  end
end
