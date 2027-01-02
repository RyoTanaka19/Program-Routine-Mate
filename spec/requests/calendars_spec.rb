require 'rails_helper'

RSpec.describe "学習カレンダー", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user) }
  let(:genre) { create(:study_genre, user: user, name: "Ruby") }

  before { travel_to Time.zone.local(2027, 1, 20, 12) }

  def log(date, **values)
    create(:study_log, user: user, study_genre: genre, date: Date.parse(date), **values)
  end

  def page
    Nokogiri::HTML(response.body)
  end

  def marked
    page.css("[data-date]").map { |cell| cell["data-date"] }
  end

  it "ログインしていなければ、ログイン画面へ移る" do
    get calendar_path
    expect(response).to redirect_to(new_user_session_path)
  end

  it "前の場所を開いても、カレンダーが出る" do
    get "/study_reminders"
    expect(response).to redirect_to("/calendar")
  end

  context "ログインしているとき" do
    before { sign_in user }

    it "自分が記録した日にだけ、印が付く" do
      log("2027-01-04")
      log("2027-01-19")
      create(:study_log, date: Date.new(2027, 1, 10))

      get calendar_path
      expect(marked).to eq(%w[2027-01-04 2027-01-19])
      expect(page.text).to include("2027年1月", "全ジャンルで2日記録しました")
      expect(page.at_css("#calendar_progress").text).to include("Ruby", "2日目", "本日の記録を書く")
    end

    it "印の付いた日を開くと、その日の投稿だけを見られる" do
      study_log = log("2027-01-04", content: "配列")
      log("2027-01-05", content: "ハッシュ")

      get calendar_path(day: "2027-01-04")
      links = page.css("#calendar_day a")
      expect(links.map { |link| link["href"] }).to eq([ study_log_path(study_log) ])
      expect(links.text).to include("配列")
    end

    it "最初の記録の月から今月までを、行き来できる" do
      log("2026-12-31")

      get calendar_path
      expect(page.at_css("a[href='#{calendar_path(month: "2026-12")}']")).to be_present
      expect(page.at_css("a[href='#{calendar_path(month: "2027-02")}']")).to be_nil

      get calendar_path(month: "2026-12")
      expect(marked).to eq(%w[2026-12-31])
      expect(page.at_css("a[href='#{calendar_path(month: "2026-11")}']")).to be_nil
      expect(page.at_css("a[href='#{calendar_path(month: "2027-01")}']")).to be_present
    end

    it "おかしな月や、先の月を開いても、今月が出る" do
      [ { month: "abc" }, { month: "2030-01" }, { month: "1900-01" }, { day: "2027-99-99" }, { month: { a: "1" } } ].each do |params|
        get calendar_path(params)
        expect(response).to have_http_status(:ok)
        expect(page.text).to include("2027年1月")
      end
    end

    it "まだ記録がない人には、最初の1日をすすめる" do
      genre
      get calendar_path
      expect(page.text).to include("最初の1日を記録しましょう")
    end

    it "本日のマスから記録を書きに行け、0日の月は日数を出さない" do
      genre
      get calendar_path
      expect(page.at_css("#calendar_today")["href"]).to eq(new_study_log_path)
      expect(page.text).not_to include("日記録しました")

      log("2027-01-20")
      get calendar_path
      expect(page.at_css("#calendar_today")).to be_nil
    end

    it "日数は、すべてのジャンルを合わせて、同じ日を1回だけ数える" do
      log("2027-01-04")
      log("2027-01-05")
      other = create(:study_genre, user: user, name: "SQL")
      %w[2027-01-05 2027-01-06].each { |date| create(:study_log, user: user, study_genre: other, date: Date.parse(date)) }
      get calendar_path
      expect(page.text).to include("全ジャンルで3日記録しました")
      expect(page.css("[data-date]").map { |cell| cell.text.squish }).to eq([ "4 ✓ Ruby", "5 ✓ Ruby +1", "6 ✓ SQL" ])
    end

    it "ジャンルを決めていない人には、ジャンルを決める画面を案内する" do
      get calendar_path
      expect(page.at_css("#calendar_progress a")["href"]).to eq(new_study_genre_path)
      expect(page.at_css("#calendar_today")["href"]).to eq(new_study_genre_path)
    end

    it "本日の記録があれば、書くボタンの代わりに、できたことを伝える" do
      log("2027-01-20")
      get calendar_path
      expect(page.at_css("#calendar_progress").text).to include("本日の記録ができました")
      expect(page.at_css("#calendar_progress a")).to be_nil
    end

    it "21日達成した人には、次のジャンルをすすめる" do
      (0..20).each { |i| log((Date.new(2027, 1, 20) - i).iso8601) }
      get calendar_path
      expect(page.at_css("#calendar_progress").text).to include("21日達成", "次のジャンルを決める")
    end
  end
end
