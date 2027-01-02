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
    it "呼び名をそろえ、休んでも減らないことを最初に伝える" do
      sign_in create(:user)
      get root_path
      main = Nokogiri::HTML(response.body).at_css("main")
      expect(main.at_css("section").text).to include("1つのジャンルを", "休んでも、進んだ日数は減りません。")
      expect(main.at_css("a[href='#{study_logs_path}']").text).to include("投稿一覧", "学習仲間の記録を見る")
      expect(main.at_css("a[href='#{new_study_log_path}']").text).to include("本日学んだことを書く")
      expect(main.text).not_to match(/分野|テーマ|学習投稿記録一覧|最適|\|/)
    end

    let(:links) { get root_path; Nokogiri::HTML(response.body).css("main a").map { |a| a["href"] } }

    it "タブと検索結果、共有したときの名前を、画面の見出しとそろえる" do
      get root_path
      page = Nokogiri::HTML(response.body)
      heading = page.at_css("h1").text.gsub(/\s/, "")
      expect(heading).to eq("21日間、1つのジャンルを学び続ける")
      expect(page.title).to eq("#{heading} | ProgramRoutineMate")
      expect(page.at_css("meta[property='og:title']")["content"]).to eq(heading)
      expect(page.at_css("meta[name='description']")["content"]).to include("休んでも、進んだ日数は減りません。")
    end

    it "ログイン前は、読み終えたところにだけ、次に進むボタンを置く" do
      expect(links).to eq([ new_user_registration_path, new_user_session_path, study_logs_path ])
      sections = Nokogiri::HTML(response.body).css("main section")
      expect(sections.last["id"]).to eq("start")
      expect(sections.first.css("a")).to be_empty
      expect(sections.last.at_css("a[href='#{study_logs_path}']").text).to include("投稿一覧", "学習仲間の記録を見る")
    end

    it "ログイン中は、新規登録とログインのボタンを出さない" do
      sign_in create(:user)
      expect(links).not_to include(new_user_registration_path, new_user_session_path)
    end

    it "ログイン中は、よく使う4つの画面へ案内する" do
      sign_in create(:user)
      expect(links).to eq([ study_logs_path, calendar_path, new_study_genre_path, new_study_log_path ])
    end
  end

  it "使い方では、7つの手順を写真つきで案内し、だれに何が見えるかを伝える" do
    get usage_path
    page = Nokogiri::HTML(response.body)
    expect(page.at_css("title").text).to eq("使い方 | ProgramRoutineMate")
    expect(page.css("main ol > li img").map { |image| image["src"][/usage\/(\w+)/, 1] }).to eq(%w[genres record quiz challenge calendar badges posts])
    expect(page.at_css("#questions").text).to include("AIの問題と回答は、自分だけに見えます。")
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
