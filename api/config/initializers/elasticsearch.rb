# Create the contacts index on boot of the web process (idempotent). Jobs create it lazily too.
Rails.application.config.after_initialize do
  ContactSearch.ensure_index! if defined?(Rails::Server) || ENV["ES_ENSURE_INDEX"] == "1"
rescue StandardError => e
  Rails.logger.warn({ event: "es_index_skipped", error: e.message }.to_json)
end
