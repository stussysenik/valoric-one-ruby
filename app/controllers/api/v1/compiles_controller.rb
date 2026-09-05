module Api
  module V1
    # The chargeable surface. POST /api/v1/compile with { boxmd: "..." }.
    # Each successful call consumes one unit of the account's monthly quota.
    class CompilesController < BaseController
      # Body size cap: 64 KB of box.md source.
      MAX_SOURCE = 64 * 1024

      def create
        source = compile_params.to_s
        if source.blank?
          return render json: { error: 'boxmd is required.' }, status: :unprocessable_entity
        end
        if source.bytesize > MAX_SOURCE
          return render json: { error: "boxmd exceeds #{MAX_SOURCE} byte limit." }, status: :payload_too_large
        end

        if current_user.over_limit?
          return render json: {
            error: 'Quota exceeded.',
            quota: { plan: current_user.plan, limit: current_user.limit,
                     used: current_user.period_compilations_count, remaining: current_user.remaining }
          }, status: :too_many_requests
        end

        result = BoxSystem.compile(source)
        current_user.track_compilation!
        Compilation.create!(user: current_user, api_key: current_api_key,
                            ok: result[:ok], source_length: source.bytesize,
                            kind: 'api', ip: request.remote_ip)

        status_code = result[:ok] ? :ok : :unprocessable_entity
        render json: {
          ok: result[:ok],
          error: result[:error],
          html: result[:html],
          css: result[:css],
          warnings: result[:warnings],
          quota: { plan: current_user.plan, limit: current_user.limit,
                   used: current_user.period_compilations_count, remaining: current_user.remaining }
        }, status: status_code
      end

      # GET /api/v1/usage — current quota + recent compilation count.
      def usage
        render json: {
          plan: current_user.plan,
          limit: current_user.limit,
          used: current_user.period_compilations_count,
          remaining: current_user.remaining,
          period_reset_at: current_user.period_reset_at&.iso8601 || Time.current.beginning_of_month.iso8601,
          total_compilations: current_user.compilations_count
        }
      end

      private

      def compile_params
        params[:boxmd] || params.dig(:compile, :boxmd) || params.dig(:box, :boxmd)
      end
    end
  end
end
