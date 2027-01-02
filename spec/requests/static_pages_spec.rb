require 'rails_helper'

RSpec.describe "案内の画面", type: :request do
  it "個人が運営する無料のサービスとして書かれている" do
    [ terms_path, privacy_path ].each do |path|
      get path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("個人が開発・運営しているサービス")
      expect(response.body).not_to match(/当社|有償|購買|買収/)
    end
  end

  describe "トップ画面" do
    let(:links) { get root_path; Nokogiri::HTML(response.body).css("main a").map { |a| a["href"] } }

    it "ログイン前は、ヘッダーと重なるボタンを置かない" do
      expect(links).to be_empty
      expect(response.body).to include("使い方は、3つだけ")
    end

    it "ログイン中は、よく使う4つの画面へ案内する" do
      sign_in create(:user)
      expect(links).to eq([ study_logs_path, calendar_path, new_study_genre_path, new_study_log_path ])
    end
  end

  it "タブ・共有・ホーム画面のアイコンを、男の子の絵にそろえる" do
    get root_path
    page = Nokogiri::HTML(response.body)
    expect(page.at_css("link[rel=icon]")["href"]).to include("favicon")
    expect(page.at_css("link[rel=apple-touch-icon]")["href"]).to eq("/icon.png")
    expect(page.at_css("meta[property='og:image']")["content"]).to include("mate")

    get pwa_manifest_path(format: :json)
    expect(response.parsed_body).to include("name" => "ProgramRoutineMate", "start_url" => "/")
  end

  it "どの画面でも、フッターを画面の下に固定して出す" do
    [ root_path, study_logs_path, usage_path, new_user_session_path ].each do |path|
      get path
      footer = Nokogiri::HTML(response.body).at_css("footer")
      expect(footer["class"].split).to include("sticky", "bottom-0")
      expect(footer.css("a").map { |link| link["href"] }).to eq([ terms_path, privacy_path, contact_path ])
    end
  end
end
