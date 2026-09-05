class ShowcaseController < ApplicationController
  # Public JSON endpoint — skip CSRF for XHR/fetch requests (the showcase's live
  # preview posts JSON from the browser). HTML GET (index) still protected.
  protect_from_forgery with: :null_session, if: -> { request.format.json? }

  # Public interactive showcase. Compiles client-side via the API is overkill;
  # we expose a light server-side compile endpoint for the live preview so the
  # showcase works without an API key (rate-limited by IP).
  def index; end

  # POST /showcase/compile — public, unauthenticated, IP rate-limited.
  # Returns compiled HTML+CSS for the live preview.
  def compile
    source = params[:boxmd].to_s
    if source.blank? || source.bytesize > 64 * 1024
      return render json: { ok: false, error: 'boxmd must be present and under 64KB.', html: '', css: '' }
    end

    result = BoxSystem.compile(source)
    # Best-effort usage logging for unauthenticated showcase use.
    Compilation.create!(user: preview_user, ok: result[:ok],
                        source_length: source.bytesize, kind: 'showcase',
                        ip: request.remote_ip) if preview_user
    render json: result.slice(:ok, :error, :html, :css, :warnings)
  end

  private

  # Anonymous showcase compilations are attributed to a system user if present.
  def preview_user
    @preview_user ||= User.find_by(email: 'showcase@localhost')
  end
end
