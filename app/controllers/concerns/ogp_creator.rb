class OgpCreator
  require "mini_magick"
  BASE_IMAGE_PATH = "./app/assets/images/mate.png"
  GRAVITY = "north"
  FONT ="./app/assets/fonts/NotoSansJP-Regular.ttf"
  # 2行以上のときは、下の絵に重ならない大きさと位置にする
  ONE_LINE = { size: 60, position: "+0+100" }.freeze
  MULTI_LINE = { size: 44, position: "+0+20" }.freeze
  INDENTION_COUNT = 18
  ROW_LIMIT = 3

  def self.build(text)
    text = prepare_text(text)
    layout = text.include?("\n") ? MULTI_LINE : ONE_LINE
    image = MiniMagick::Image.open(BASE_IMAGE_PATH)
    image.combine_options do |config|
      config.font FONT
      config.fill "red"
      config.gravity GRAVITY
      config.pointsize layout[:size]
      config.annotate layout[:position], escape(text)
    end
  end

  def self.prepare_text(text)
    text.to_s.scan(/.{1,#{INDENTION_COUNT}}/)[0...ROW_LIMIT].join("\n")
  end

  # ImageMagickでは「%」「\」「先頭の@」に特別な意味があるので、ただの文字として扱わせる
  # （先頭の@は「ファイルの中身を読む」という命令になる）
  def self.escape(text)
    text.gsub("\\") { "\\\\" }.gsub("%", "%%").sub(/\A@/) { "\\@" }
  end
  private_class_method :prepare_text, :escape
end
