ActiveSupport::Notifications.subscribe("process_action.action_controller") do |*args|
  event = ActiveSupport::Notifications::Event.new(*args)
  p = event.payload
  next if p[:controller] == "MetricsController"

  labels = { controller: p[:controller].to_s.delete_suffix("Controller").underscore, action: p[:action].to_s, status: p[:status].to_s }
  Metrics.http_requests.increment(labels: labels)
  Metrics.http_duration.observe(event.duration / 1000.0, labels: labels.except(:status))
end
