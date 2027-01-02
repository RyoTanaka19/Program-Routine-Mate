require 'rails_helper'

RSpec.describe "ヘッダーと画面の名前", type: :request do
  let(:user) { create(:user) }
  let!(:genre) { create(:study_genre, user: user, name: "Ruby") }

  before { sign_in user }

  def page
    Nokogiri::HTML(response.body)
  end

  it "今いる画面にだけ、印が付く" do
    {
      usage_path => "使い方", study_logs_path => "投稿一覧", calendar_path => "カレンダー", study_genres_path => "ジャンル",
      new_study_log_path => "投稿", notifications_path => "通知", study_badges_path => "メニュー", study_answers_path => "メニュー", user_path(user) => "メニュー"
    }.each do |path, label|
      get path
      marked = page.css("a[aria-current], button[aria-current]").reject { |node| node.ancestors("#user-menu").any? }
      underlined = page.css(".border-b-2.border-white").map { |node| node.text.strip }
      expect(underlined).to eq([ label ]), path
      expect(marked.size).to eq(label == "メニュー" ? 0 : 1), path
    end
  end

  it "ほかの人のプロフィールでは、メニューに印を付けない" do
    get user_path(create(:user))
    expect(page.css(".border-b-2.border-white")).to be_empty
  end

  it "ジャンルとカレンダーの画面に、専用の名前が付く" do
    get study_genres_path
    expect(page.title).to start_with("ジャンル")
    get calendar_path
    expect(page.title).to start_with("学習カレンダー")
  end

  it "変えるときの注意は、記録があるときだけ出す" do
    get study_genres_path
    expect(page.at_css("#current_genre").text).not_to include("変えると1日目から")
    create(:study_log, user: user, study_genre: genre)
    get study_genres_path
    expect(page.at_css("#current_genre").text).to include("変えると1日目から")
  end
end
