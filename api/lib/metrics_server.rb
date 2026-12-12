require "webrick"

# Serves the Sidekiq process's own registry on :9394/metrics for Prometheus.
module MetricsServer
  def self.start(port:)
    server = WEBrick::HTTPServer.new(Port: port, BindAddress: "0.0.0.0", Logger: WEBrick::Log.new(File::NULL), AccessLog: [])
    server.mount_proc("/metrics") do |_req, res|
      res["Content-Type"] = Prometheus::Client::Formats::Text::CONTENT_TYPE
      res.body = Metrics.render
    end
    server.mount_proc("/healthz") { |_req, res| res.body = %({"status":"ok"}) }
    Thread.new { server.start }
  end
end
