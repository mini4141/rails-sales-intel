RSpec.describe EnrichContactJob do
  it "scores the contact, indexes it and counts it on its import" do
    import = Import.create!(file: "file:///dev/null", rows: 1, status: "enriching")
    contact = Contact.create!(name: "Ada Park", email: "ada@x.example", company: "Bluepeak", title: "VP Sales", import_id: import.id)

    described_class.new.perform(contact.id.to_s)

    expect(contact.reload).to have_attributes(score: 90, company_size: "51-200")
    expect(contact.enriched_at).to be_present
    expect(import.reload).to have_attributes(enriched: 1, status: "done")
    ContactSearch.refresh!
    expect(ContactSearch.search(q: "Bluepeak")[:total]).to eq(1)
  end
end
