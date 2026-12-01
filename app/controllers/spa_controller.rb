# Serves the built Vite app (public/index.html) for client-side routes such as /auth/callback.
class SpaController < ActionController::API
  def index
    index = Rails.public_path.join("index.html")
    return head :not_found unless index.exist?

    send_file index, type: "text/html", disposition: "inline"
  end
end
