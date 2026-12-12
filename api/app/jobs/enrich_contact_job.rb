# Scores one contact with the Python service, saves the result and indexes it for search.
class EnrichContactJob
  include Sidekiq::Job
  sidekiq_options queue: "enrichment", retry: 5

  def perform(contact_id)
    contact = Contact.find(contact_id)
    result = ScoringClient.score(contact)
    contact.set(score: result.fetch("score"), company_size: result.fetch("company_size"), enriched_at: Time.now.utc)
    ContactSearch.index(contact)
    Import.count_enriched!(contact.import_id) if contact.import_id
  end
end
