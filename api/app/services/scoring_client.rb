require "net/http"

# REST client for the Python scoring service (POST /score).
module ScoringClient
  module_function

  def score(contact)
    uri = URI.join(ENV.fetch("SCORING_URL", "http://localhost:8000"), "/score")
    body = { name: contact.name, email: contact.email, company: contact.company, title: contact.title }
    res = Net::HTTP.start(uri.host, uri.port, open_timeout: 2, read_timeout: 5) do |http|
      http.post(uri.path, body.to_json, "content-type" => "application/json")
    end
    raise "scoring returned #{res.code}" unless res.is_a?(Net::HTTPSuccess)

    JSON.parse(res.body)
  end
end
