# 写真に入っている撮影場所（位置情報）や日時などを、保存する前に消す
module PhotoPrivacy
  extend ActiveSupport::Concern

  included do
    process :remove_photo_details
  end

  # 写真の向きは、消す前に見た目どおりに直される（CarrierWaveの画像処理の標準の動き）
  def remove_photo_details
    minimagick! { |image| image.strip }
  end
end
