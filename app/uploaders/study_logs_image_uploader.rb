class StudyLogsImageUploader < CarrierWave::Uploader::Base
  include CarrierWave::MiniMagick
  include PhotoPrivacy

  CONTENT_TYPES = %w[ image/jpeg image/png image/gif ].freeze
  TYPE_NAMES = "JPEG・PNG・GIF".freeze # 画面に出す名前
  MAX_SIZE = 10.megabytes


  def store_dir
    "uploads/#{model.class.to_s.underscore}/#{mounted_as}/#{model.id}"
  end


  def default_url(*args)
    "/images/fallback/" + [ version_name, "default_study_logs_image.png" ].compact.join("_")
  end


  def extension_allowlist
    %w[jpg jpeg gif png]
  end


  def content_type_allowlist
    CONTENT_TYPES
  end

  def size_range
    0..MAX_SIZE
  end


  # コードの写真の文字が読める大きさで残す
  process resize_to_limit: [ 1600, 1600 ]
end
