require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_job/railtie"
require "action_controller/railtie"

Bundler.require(*Rails.groups)

module SalesIntel
  class Application < Rails::Application
    config.load_defaults 7.1
    config.api_only = true

    # Sidekiq Web needs a session; the API itself is stateless.
    config.session_store :cookie_store, key: "_sales_intel"
    config.middleware.use ActionDispatch::Cookies
    config.middleware.use config.session_store, config.session_options
    config.middleware.use Rack::Attack

    config.cache_store = :redis_cache_store, { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0"), namespace: "cache" }

    # Structured JSON logs to stdout.
    config.logger = ActiveSupport::Logger.new($stdout)
    config.log_level = ENV.fetch("LOG_LEVEL", "info")
    config.lograge.enabled = true
    config.lograge.formatter = Lograge::Formatters::Json.new
    config.lograge.custom_options = ->(event) { { time: Time.now.utc.iso8601(3), service: "api", request_id: event.payload[:request_id] }.compact }
  end
end
