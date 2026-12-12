# Counters for the search page and the queue-drain log.
class StatsController < ApplicationController
  def show
    stats = Sidekiq::Stats.new
    render json: {
      contacts: Contact.count,
      enriched: Contact.where(:score.ne => nil).count,
      queues: stats.queues,
      enqueued: stats.enqueued,
      processed: stats.processed,
      failed: stats.failed,
      busy: Sidekiq::ProcessSet.new.sum { |p| p["busy"].to_i }
    }
  end
end
