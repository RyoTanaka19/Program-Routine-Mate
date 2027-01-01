require 'rails_helper'

RSpec.describe "SNSで共有したときの絵", type: :request do
  def image(text)
    get images_ogp_path, params: { text: text }
    expect(response).to have_http_status(:ok), text
    expect(response.media_type).to eq("image/png")
    MiniMagick::Image.read(response.body).signature
  end

  it "記号が入っていても、文字として絵に入れる" do
    blank = image("")
    [ "配列の使い方", "it's \"map\"", "100%", "C:\\temp", "' fill blue rectangle 0,0 1400,800 '" ].each do |text|
      expect(image(text)).not_to eq(blank), text
    end
  end

  it "入力された文字を、命令として使わない" do
    expect(image("%w")).not_to eq(image("1472"))                  # 絵の横幅に置きかわらない
    expect(image("@.ruby-version")).not_to eq(image(File.read(".ruby-version").strip)) # ファイルの中身を読まない
  end
end
