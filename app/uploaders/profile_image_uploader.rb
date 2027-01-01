class ProfileImageUploader < CarrierWave::Uploader::Base
  include CarrierWave::MiniMagick
  include PhotoPrivacy

  CONTENT_TYPES = %w[ image/jpeg image/png image/webp ].freeze
  TYPE_NAMES = "JPEG・PNG".freeze # 画面に出す名前
  MAX_SIZE = 2.megabytes


  def store_dir
    "uploads/#{model.class.to_s.underscore}/#{mounted_as}/#{model.id}"
  end


  def default_url(*args)
    "/images/fallback/" + [ version_name, "default_study_logs_image.png" ].compact.join("_")
  end


  def extension_allowlist
    %w[jpg jpeg png webp]
  end

  def content_type_allowlist
    CONTENT_TYPES
  end

  def size_range
    0..MAX_SIZE
  end


  process resize_to_limit: [ 800, 800 ]


  version :thumb do
    process resize_to_fill: [ 40, 40 ]
  end
end
