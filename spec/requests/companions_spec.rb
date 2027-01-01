require 'rails_helper'

RSpec.describe "今週学習した人", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:me) { create(:user, name: "花子") }

  before do
    travel_to Time.zone.local(2027, 1, 6, 12) # 水曜日
    sign_in me
  end

  def record(user, *dates, genre: user.current_genre || create(:study_genre, user: user, name: "Ruby"))
    dates.each { |date| create(:study_log, user: user, study_genre: genre, date: date, created_at: date.in_time_zone + 9.hours) }
  end

  def page
    Nokogiri::HTML(response.body)
  end

  def names
    page.css("[data-companion] .font-bold.text-gray-800").map { |name| name.text.strip }
  end

  it "今週（月曜日から）記録した人だけを、最後に記録した人から並べる" do
    taro, jiro, saburo = %w[太郎 次郎 三郎].map { |name| create(:user, name: name) }
    record(taro, Date.new(2027, 1, 2), Date.new(2027, 1, 4), Date.new(2027, 1, 5))
    record(jiro, Date.new(2027, 1, 3)) # 先週の日曜日
    record(saburo, Date.new(2027, 1, 4))
    record(me, Date.new(2027, 1, 6))

    get companions_users_path
    expect(names).to eq([ "あなた", "太郎さん", "三郎さん" ])
    expect(page.at_css("main").text).to include("今週は3人が記録しました")
    expect(page.at_css("[data-companion='#{taro.id}']").text).to include("Ruby", "21日中、3日目")
    expect(page.at_css("[data-companion='#{taro.id}'] a")["href"]).to eq(user_path(taro))
  end

  it "ジャンルを変えた人は、今のジャンルの日数を出す" do
    record(me, Date.new(2027, 1, 4), genre: create(:study_genre, user: me, name: "Ruby"))
    record(me, Date.new(2027, 1, 5), genre: create(:study_genre, user: me, name: "SQL"))
    get companions_users_path
    expect(names).to eq([ "あなた" ])
    expect(page.at_css("[data-companion]").text).to include("SQL", "21日中、1日目")
  end

  it "1人だけのときは、人数を出さない" do
    record(me, Date.new(2027, 1, 6))
    get companions_users_path
    expect(page.at_css("main").text).to include("あなたが、今週の最初の1人です！")
    expect(page.at_css("main").text).not_to include("1人が記録しました")
  end

  it "まだ記録していない人には、次の一歩を案内する" do
    get companions_users_path
    expect(page.at_css("main").text).to include("今週の最初の1人になりましょう")
    expect(page.at_css("main a[href='#{new_study_genre_path}']")).to be_present

    create(:study_genre, user: me)
    get companions_users_path
    expect(page.at_css("main a[href='#{new_study_log_path}']").text).to include("今日の記録を書く")
  end

  it "人が増えても、データベースへの問い合わせは増えない" do
    count_queries = lambda do
      queries = 0
      counter = ->(*, payload) { queries += 1 unless payload[:name] == "SCHEMA" }
      ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { get companions_users_path }
      queries
    end
    2.times { record(create(:user), Date.new(2027, 1, 5)) }
    get companions_users_path
    before = count_queries.call
    5.times { record(create(:user), Date.new(2027, 1, 5)) }
    expect(count_queries.call).to eq(before)
  end

  it "前のランキングの場所から、案内する" do
    get "/users/ranking"
    expect(response).to redirect_to("/users/companions")
  end

  it "タブの名前と題名をそろえ、何の一覧かを説明する" do
    sign_in create(:user)
    get companions_users_path
    page = Nokogiri::HTML(response.body)
    expect(page.title).to eq("今週学習した人 | ProgramRoutineMate")
    expect(page.at_css("h1").text).to eq("今週学習した人")
    expect(page.at_css("main").text).to include("月曜日から今日までに、学習を記録した人です。")
  end

  it "今週書いた人にも、今日まだなら書くボタンを出す" do
    record(me, Date.new(2027, 1, 4))
    get companions_users_path
    expect(page.at_css("main a[href='#{new_study_log_path}']").text).to include("今日の記録を書く")
    expect(page.at_css("main").text).to include("名前を押すと、その人の投稿を見られます。")
    expect(page.at_css("main").text).not_to include("あなたもここに並びます")

    record(me, Time.zone.today)
    get companions_users_path
    expect(page.at_css("main a[href='#{new_study_log_path}']")).to be_nil
  end

  it "だれもいないときは、投稿一覧へも案内する" do
    get companions_users_path
    expect(page.at_css("main a[href='#{study_logs_path}']").text).to include("投稿一覧を見る")
    expect(page.at_css("main").text).not_to include("名前を押すと")
  end
end
