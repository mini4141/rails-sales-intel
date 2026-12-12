class Contact
  include Mongoid::Document
  include Mongoid::Timestamps

  field :name, type: String
  field :email, type: String
  field :company, type: String
  field :title, type: String
  field :score, type: Integer
  field :company_size, type: String
  field :enriched_at, type: Time
  field :import_id, type: BSON::ObjectId

  index({ import_id: 1 })
  index({ company: 1 })

  def search_document
    { name: name, email: email, company: company, title: title, score: score,
      company_size: company_size, enriched_at: enriched_at&.iso8601 }
  end

  def as_json(*)
    search_document.merge(id: id.to_s)
  end
end
