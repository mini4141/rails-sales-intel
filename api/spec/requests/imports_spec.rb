RSpec.describe "Imports API" do
  it "stores the CSV, enqueues one job per row, enriches and indexes every contact" do
    rows = [["Ada Park", "ada@bluepeak.example", "Bluepeak Logistics", "VP Sales"],
            ["Ben Ito", "ben@bluepeak.example", "Bluepeak Logistics", "Engineer"],
            ["Cy Ruiz", "cy@northwind.example", "Northwind Analytics", "CTO"]]

    post "/imports", params: { file: csv_upload(rows) }
    expect(response).to have_http_status(:accepted)
    import_id = response.parsed_body["id"]
    expect(ImportJob.jobs.size).to eq(1)

    ImportJob.drain
    expect(Contact.count).to eq(3)
    expect(EnrichContactJob.jobs.size).to eq(3)

    EnrichContactJob.drain
    expect(Contact.where(:score.ne => nil).count).to eq(3)

    get "/imports/#{import_id}"
    expect(response.parsed_body).to include("rows" => 3, "enriched" => 3, "status" => "done")
  end
end
