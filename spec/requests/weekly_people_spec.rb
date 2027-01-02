require 'rails_helper'

RSpec.describe "投稿一覧の、今週記録した人数", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  before { travel_to Time.zone.local(2027, 1, 6, 12) } # 水曜日

  def record(user, *dates)
    genre = create(:study_genre, user: user, name: "Ruby")
    dates.each { |date| create(:study_log, user: user, study_genre: genre, date: date) }
  end

  def message(params = {})
    get study_logs_path, params: params
    Nokogiri::HTML(response.body).at_css("#weekly_people")&.text
  end

  it "月曜日から本日までに記録した人を、1人1回だけ数える" do
    record(create(:user), Date.new(2027, 1, 4), Date.new(2027, 1, 5))
    record(create(:user), Date.new(2027, 1, 6))
    record(create(:user), Date.new(2027, 1, 3)) # 先週の日曜日
    expect(message).to eq("今週は2人が記録しました")
  end

  it "0人と1人のときは、出さない" do
    expect(message).to be_nil
    record(create(:user), Date.new(2027, 1, 6))
    expect(message).to be_nil
  end

  it "検索した結果には、出さない" do
    2.times { record(create(:user), Date.new(2027, 1, 6)) }
    expect(message(q: { study_genre_name_eq: "Ruby" })).to be_nil
  end

  it "前の「今週学習した人」とランキングの場所から、投稿一覧へ案内する" do
    %w[/users/companions /users/ranking].each do |path|
      get path
      expect(response).to redirect_to("/study_logs")
    end
  end
end
