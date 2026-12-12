class HealthController < ApplicationController
  def show
    checks = {
      mongo: check { Mongoid.default_client.database.command(ping: 1) },
      redis: check { Sidekiq.redis { |r| r.call("PING") } },
      elasticsearch: check { ContactSearch.client.ping }
    }
    ok = checks.values.all?("ok")
    render json: { status: ok ? "ok" : "degraded", **checks }, status: ok ? :ok : :service_unavailable
  end

  private

  def check
    yield
    "ok"
  rescue StandardError => e
    "error: #{e.class}"
  end
end
