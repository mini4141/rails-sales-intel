# Where uploaded CSV files live: S3 when IMPORT_BUCKET is set (cloud, IRSA credentials),
# otherwise a directory on a shared volume (local).
module ImportStorage
  module_function

  def put(key, data)
    if bucket
      s3.put_object(bucket: bucket, key: key, body: data, content_type: "text/csv")
      "s3://#{bucket}/#{key}"
    else
      path = File.join(dir, key)
      FileUtils.mkdir_p(File.dirname(path))
      File.binwrite(path, data)
      "file://#{path}"
    end
  end

  def get(location)
    if location.start_with?("s3://")
      b, k = location.delete_prefix("s3://").split("/", 2)
      s3.get_object(bucket: b, key: k).body.read
    else
      File.binread(location.delete_prefix("file://"))
    end
  end

  def bucket = ENV["IMPORT_BUCKET"].presence
  def dir = ENV.fetch("IMPORT_DIR", Rails.root.join("tmp/imports").to_s)
  def s3 = (@s3 ||= Aws::S3::Client.new(region: ENV.fetch("AWS_REGION", "ap-southeast-2")))
end
