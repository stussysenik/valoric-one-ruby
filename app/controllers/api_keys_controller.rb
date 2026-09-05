class ApiKeysController < ApplicationController
  before_action :require_login!

  def create
    key = current_user.api_keys.create!(api_key_params)
    redirect_to dashboard_path, notice: "Key created: #{key.token}"
  end

  def destroy
    key = current_user.api_keys.find(params[:id])
    key.update!(active: false)
    redirect_to dashboard_path, notice: 'Key revoked.'
  end

  private

  def api_key_params
    params.require(:api_key).permit(:name)
  end
end
