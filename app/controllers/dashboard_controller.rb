class DashboardController < ApplicationController
  before_action :require_login!

  def show
    @api_keys = current_user.api_keys.order(:created_at)
    @recent = current_user.compilations.order(created_at: :desc).limit(20)
  end
end
