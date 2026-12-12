# Sidekiq server middleware: count every job and time it.
class JobMetrics
  include Sidekiq::ServerMiddleware

  def call(job_instance, _msg, _queue)
    name = job_instance.class.name
    started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    yield
    Metrics.jobs.increment(labels: { worker: name, status: "ok" })
  rescue StandardError
    Metrics.jobs.increment(labels: { worker: name, status: "failed" })
    raise
  ensure
    Metrics.job_duration.observe(Process.clock_gettime(Process::CLOCK_MONOTONIC) - started, labels: { worker: name }) if started
  end
end
