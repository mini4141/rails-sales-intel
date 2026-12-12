class MetricsController < ApplicationController
  def show
    Metrics.refresh_gauges!
    render plain: Metrics.render, content_type: Prometheus::Client::Formats::Text::CONTENT_TYPE
  end
end
