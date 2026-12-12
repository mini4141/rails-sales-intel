require "prometheus/client"
require "prometheus/client/formats/text"

# Prometheus metrics. Each process (Puma, Sidekiq) has its own registry; queue gauges
# come from Redis at scrape time, so the API's /metrics reports the global queue state.
module Metrics
  REGISTRY = Prometheus::Client.registry

  def self.metric(name)
    REGISTRY.get(name) || yield
  end

  def self.http_requests
    metric(:http_requests_total) { REGISTRY.counter(:http_requests_total, docstring: "HTTP requests", labels: %i[controller action status]) }
  end

  def self.http_duration
    metric(:http_request_duration_seconds) do
      REGISTRY.histogram(:http_request_duration_seconds, docstring: "HTTP request duration", labels: %i[controller action],
                                                         buckets: [0.005, 0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5])
    end
  end

  def self.jobs
    metric(:sidekiq_jobs_total) { REGISTRY.counter(:sidekiq_jobs_total, docstring: "Sidekiq jobs run", labels: %i[worker status]) }
  end

  def self.job_duration
    metric(:sidekiq_job_duration_seconds) do
      REGISTRY.histogram(:sidekiq_job_duration_seconds, docstring: "Sidekiq job duration", labels: %i[worker],
                                                        buckets: [0.01, 0.025, 0.05, 0.1, 0.25, 0.5, 1, 2.5, 5, 10])
    end
  end

  def self.throttled
    metric(:rack_attack_throttled_total) { REGISTRY.counter(:rack_attack_throttled_total, docstring: "Requests rejected by Rack::Attack") }
  end

  def self.gauge(name, doc, labels = [])
    metric(name) { REGISTRY.gauge(name, docstring: doc, labels: labels) }
  end

  # Refresh the scrape-time gauges (queue, contacts) before rendering.
  def self.refresh_gauges!
    stats = Sidekiq::Stats.new
    gauge(:sidekiq_processed_total, "Jobs processed (all processes)").set(stats.processed)
    gauge(:sidekiq_failed_total, "Jobs failed (all processes)").set(stats.failed)
    gauge(:sidekiq_enqueued, "Jobs waiting in all queues").set(stats.enqueued)
    gauge(:sidekiq_retry_size, "Jobs waiting to retry").set(stats.retry_size)
    Sidekiq::Queue.all.each do |q|
      gauge(:sidekiq_queue_size, "Jobs waiting per queue", [:queue]).set(q.size, labels: { queue: q.name })
      gauge(:sidekiq_queue_latency_seconds, "Age of the oldest job per queue", [:queue]).set(q.latency, labels: { queue: q.name })
    end
    gauge(:contacts_total, "Contacts stored").set(Contact.count)
    gauge(:contacts_enriched, "Contacts with a score").set(Contact.where(:score.ne => nil).count)
  end

  def self.render
    Prometheus::Client::Formats::Text.marshal(REGISTRY)
  end
end
