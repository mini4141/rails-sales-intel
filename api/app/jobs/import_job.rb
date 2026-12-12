require "csv"

# Parses an uploaded CSV, stores one contact per row and enqueues one enrichment job per row.
class ImportJob
  include Sidekiq::Job
  sidekiq_options queue: "imports", retry: 3

  FIELDS = %w[name email company title].freeze

  def perform(import_id)
    import = Import.find(import_id)
    import.set(status: "parsing")
    rows = CSV.parse(ImportStorage.get(import.file), headers: true).map { |r| r.to_h.slice(*FIELDS) }
    now = Time.now.utc
    docs = rows.map { |r| r.merge("_id" => BSON::ObjectId.new, "import_id" => import.id, "created_at" => now, "updated_at" => now) }
    docs.each_slice(500) { |slice| Contact.collection.insert_many(slice) }
    import.set(rows: docs.size, status: docs.empty? ? "done" : "enriching")
    docs.each_slice(1000) { |slice| EnrichContactJob.perform_bulk(slice.map { |d| [d["_id"].to_s] }) }
    logger.info({ event: "import_parsed", import_id: import_id, rows: docs.size }.to_json)
  end
end
