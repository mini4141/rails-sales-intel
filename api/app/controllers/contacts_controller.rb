# GET /contacts?q=&min_score=&size= searches Elasticsearch; results are cached in Redis for a few seconds.
class ContactsController < ApplicationController
  def index
    key = ["contacts", params[:q].to_s.strip.downcase, params[:min_score].to_s, params.fetch(:size, 25).to_s]
    hit = true
    result = Rails.cache.fetch(key, expires_in: ENV.fetch("CACHE_TTL_SECONDS", 10).to_i.seconds) do
      hit = false
      ContactSearch.search(q: params[:q], min_score: params[:min_score], size: params.fetch(:size, 25))
    end
    response.set_header("X-Cache", hit ? "hit" : "miss")
    render json: result
  end

  def show
    render json: Contact.find(params[:id])
  end
end
