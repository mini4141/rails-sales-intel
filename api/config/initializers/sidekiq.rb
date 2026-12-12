redis = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }

Sidekiq.configure_client do |config|
  config.redis = redis
end

Sidekiq.configure_server do |config|
  config.redis = redis
  config.logger.formatter = Sidekiq::Logger::Formatters::JSON.new
  config.server_middleware { |chain| chain.add JobMetrics }
  config.on(:startup) { MetricsServer.start(port: ENV.fetch("METRICS_PORT", 9394).to_i) }
end
