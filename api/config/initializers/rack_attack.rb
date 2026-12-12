# Throttle the public API per client IP. The limit is read per request so tests can lower it.
Rack::Attack.cache.store = ActiveSupport::Cache::RedisCacheStore.new(url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0"), namespace: "rack-attack")

Rack::Attack.throttle("api/ip", limit: ->(_req) { ENV.fetch("RATE_LIMIT_PER_MIN", 1200).to_i }, period: 60) do |req|
  req.ip if req.path.start_with?("/contacts", "/imports")
end

Rack::Attack.throttled_responder = lambda do |_req|
  [429, { "content-type" => "application/json", "retry-after" => "60" }, [{ error: "rate limited" }.to_json]]
end

ActiveSupport::Notifications.subscribe("throttle.rack_attack") do |_name, _start, _finish, _id, payload|
  Metrics.throttled.increment
  Rails.logger.warn({ event: "throttled", ip: payload[:request].ip, path: payload[:request].path }.to_json)
end
