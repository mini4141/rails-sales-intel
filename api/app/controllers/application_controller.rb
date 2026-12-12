class ApplicationController < ActionController::API
  rescue_from Mongoid::Errors::DocumentNotFound do
    render json: { error: "not found" }, status: :not_found
  end
end
