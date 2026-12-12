# Process-wide helpers loaded once (not reloaded): metrics registry, Sidekiq middleware, metrics server.
require Rails.root.join("lib/metrics").to_s
require Rails.root.join("lib/job_metrics").to_s
require Rails.root.join("lib/metrics_server").to_s
