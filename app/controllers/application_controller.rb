class ApplicationController < ActionController::API
  before_action :authenticate_user!

  rescue_from ActiveRecord::RecordNotFound do
    render_error("Not found", status: :not_found)
  end

  rescue_from ActiveRecord::RecordInvalid do |e|
    render_error(e.message, details: e.record.errors.to_hash, status: :unprocessable_entity)
  end

  private

  def render_error(message, details: nil, status: :unprocessable_entity)
    render json: { error: message, details: details }.compact, status: status
  end
end
