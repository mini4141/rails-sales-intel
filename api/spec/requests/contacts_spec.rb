RSpec.describe "Contacts API" do
  before do
    [["Ada Park", "Bluepeak Logistics", "VP Sales"], ["Ben Ito", "Bluepeak Logistics", "Engineer"],
     ["Cy Ruiz", "Northwind Analytics", "CTO"]].each do |name, company, title|
      contact = Contact.create!(name: name, email: "#{name.split.first.downcase}@x.example", company: company, title: title)
      EnrichContactJob.new.perform(contact.id.to_s)
    end
    ContactSearch.refresh!
  end

  it "searches by company name and filters by score" do
    get "/contacts", params: { q: "bluepeak" }
    expect(response).to have_http_status(:ok)
    expect(response.parsed_body["total"]).to eq(2)
    expect(response.parsed_body["results"].map { |c| c["company"] }.uniq).to eq(["Bluepeak Logistics"])

    get "/contacts", params: { q: "bluepeak", min_score: 80 }
    expect(response.parsed_body["results"].map { |c| c["name"] }).to eq(["Ada Park"])
  end

  it "serves a repeated search from the Redis cache" do
    get "/contacts", params: { q: "northwind" }
    expect(response.headers["X-Cache"]).to eq("miss")
    get "/contacts", params: { q: "northwind" }
    expect(response.headers["X-Cache"]).to eq("hit")
    expect(response.parsed_body["total"]).to eq(1)
  end

  it "returns one contact by id" do
    contact = Contact.first
    get "/contacts/#{contact.id}"
    expect(response.parsed_body).to include("id" => contact.id.to_s, "company" => contact.company)
  end

  it "rate limits a client with Rack::Attack" do
    ENV["RATE_LIMIT_PER_MIN"] = "2"
    statuses = 3.times.map { get("/contacts", headers: { "REMOTE_ADDR" => "10.9.9.9" }) && response.status }
    expect(statuses).to eq([200, 200, 429])
  ensure
    ENV.delete("RATE_LIMIT_PER_MIN")
  end
end
