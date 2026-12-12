ENV["RAILS_ENV"] ||= "test"
ENV["SCORING_URL"] = "http://scoring.test:8000"
ENV["ES_INDEX"] ||= "contacts_test"
require_relative "../config/environment"
require "rspec/rails"
require "webmock/rspec"
require "sidekiq/testing"

# Real MongoDB, Redis and Elasticsearch; only the Python scoring service is stubbed (pytest covers it).
WebMock.disable_net_connect!(allow: ->(uri) { uri.host != "scoring.test" })
Sidekiq::Testing.fake!

module CsvHelper
  def csv_upload(rows)
    body = "name,email,company,title\n" + rows.map { |r| r.join(",") }.join("\n") + "\n"
    Rack::Test::UploadedFile.new(StringIO.new(body), "text/csv", original_filename: "contacts.csv")
  end
end

RSpec.configure do |config|
  config.infer_spec_type_from_file_location!
  config.include CsvHelper
  config.before do
    Mongoid.purge!
    ContactSearch.reset!
    Rails.cache.clear
    Rack::Attack.reset!
    Sidekiq::Job.clear_all
    stub_request(:post, "http://scoring.test:8000/score").to_return do |req|
      title = JSON.parse(req.body)["title"].to_s
      { status: 200, headers: { "content-type" => "application/json" },
        body: { score: title.include?("VP") ? 90 : 40, company_size: "51-200" }.to_json }
    end
  end
end
