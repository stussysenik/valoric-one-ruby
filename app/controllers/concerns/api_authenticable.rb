module ApiAuthenticable
  extend ActiveSupport::Concern

  included do
    before_action :authenticate_api_request!
    attr_reader :current_api_key, :current_user
  end

  private

  def authenticate_api_request!
    token = request.headers['X-API-Key'].to_s.strip
    token = token.sub(/\Abearer\s+/i, '')

    if token.blank?
      render json: { error: 'Missing API key. Include X-API-Key header.' }, status: :unauthorized
      return
    end

    @current_api_key = ApiKey.includes(:user).find_by(token: token, active: true)
    unless @current_api_key
      render json: { error: 'Invalid or revoked API key.' }, status: :unauthorized
      return
    end

    @current_user = @current_api_key.user
    @current_api_key.touch_last_used!
  end
end
