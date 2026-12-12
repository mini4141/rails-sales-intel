# Elasticsearch index for contacts: match on name, company, title and email, filter by score.
module ContactSearch
  INDEX = ENV.fetch("ES_INDEX", "contacts")

  MAPPINGS = {
    properties: {
      name: { type: "text" },
      email: { type: "keyword" },
      company: { type: "text", fields: { raw: { type: "keyword" } } },
      title: { type: "text" },
      score: { type: "integer" },
      company_size: { type: "keyword" },
      enriched_at: { type: "date" }
    }
  }.freeze

  module_function

  def client
    @client ||= Elasticsearch::Client.new(url: ENV.fetch("ELASTICSEARCH_URL", "http://localhost:9200"), retry_on_failure: 2,
                                          transport_options: { request: { timeout: 10 } })
  end

  def ensure_index!
    return if client.indices.exists?(index: INDEX)

    client.indices.create(index: INDEX, body: { settings: { number_of_shards: 1, number_of_replicas: 0 }, mappings: MAPPINGS })
  rescue Elastic::Transport::Transport::Errors::BadRequest => e
    raise unless e.message.include?("resource_already_exists_exception")
  end

  def index(contact)
    client.index(index: INDEX, id: contact.id.to_s, body: contact.search_document)
  end

  def search(q: nil, min_score: nil, size: 25)
    must = q.present? ? [{ multi_match: { query: q, fields: %w[company^3 name title email] } }] : [{ match_all: {} }]
    filter = min_score.present? ? [{ range: { score: { gte: min_score.to_i } } }] : []
    res = client.search(index: INDEX, body: { query: { bool: { must: must, filter: filter } }, size: size.to_i.clamp(1, 100),
                                              sort: [{ _score: "desc" }, { score: "desc" }], track_total_hits: true })
    { total: res["hits"]["total"]["value"], took_ms: res["took"],
      results: res["hits"]["hits"].map { |h| h["_source"].merge("id" => h["_id"]) } }
  end

  def refresh!
    client.indices.refresh(index: INDEX)
  end

  def reset!
    client.indices.delete(index: INDEX, ignore_unavailable: true)
    ensure_index!
  end
end
