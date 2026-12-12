RSpec.describe "Health and metrics" do
  it "reports every dependency as ok" do
    get "/healthz"
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body).to eq("status" => "ok", "mongo" => "ok", "redis" => "ok", "elasticsearch" => "ok")
  end

  it "exports Prometheus metrics" do
    get "/stats"
    get "/metrics"
    expect(response.body).to include("sidekiq_enqueued", "contacts_total", "http_requests_total")
  end
end
