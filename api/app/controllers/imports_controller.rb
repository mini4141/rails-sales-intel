# POST /imports takes a CSV (multipart field "file" or a text/csv body), stores it and enqueues the import.
class ImportsController < ApplicationController
  def index
    render json: Import.order_by(created_at: :desc).limit(20)
  end

  def create
    data = params[:file].respond_to?(:read) ? params[:file].read : request.raw_post
    return render(json: { error: "empty file" }, status: :unprocessable_entity) if data.blank?

    import = Import.new
    import.file = ImportStorage.put("imports/#{import.id}.csv", data)
    import.save!
    ImportJob.perform_async(import.id.to_s)
    render json: import, status: :accepted
  end

  def show
    render json: Import.find(params[:id])
  end
end
