class Import
  include Mongoid::Document
  include Mongoid::Timestamps

  STATUSES = %w[queued parsing enriching done].freeze

  field :file, type: String
  field :rows, type: Integer, default: 0
  field :enriched, type: Integer, default: 0
  field :status, type: String, default: "queued"

  # Atomic counter: the last enrichment job to finish marks the import done.
  def self.count_enriched!(id)
    doc = where(_id: id).find_one_and_update({ "$inc" => { enriched: 1 } }, return_document: :after)
    where(_id: id, status: "enriching").update_all(status: "done") if doc && doc.enriched >= doc.rows
  end

  def as_json(*)
    { id: id.to_s, file: file, rows: rows, enriched: enriched, status: status, created_at: created_at&.iso8601 }
  end
end
