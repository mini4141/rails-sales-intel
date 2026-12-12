# Single process so the in-process Prometheus registry is the one /metrics serves.
threads_count = ENV.fetch("RAILS_MAX_THREADS", 5).to_i
threads threads_count, threads_count
port ENV.fetch("PORT", 3000)
workers 0
