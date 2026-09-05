module Api
  module V1
    class BaseController < ActionController::API
      include ApiAuthenticable
    end
  end
end
