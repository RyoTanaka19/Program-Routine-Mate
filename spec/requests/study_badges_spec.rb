require 'rails_helper'

RSpec.describe "学習バッジ", type: :request do
  let(:user) { create(:user) }

  before { sign_in user }

  def page
    Nokogiri::HTML(response.body)
  end

  def badges
    page.css("[data-badge]").to_h { |li| [ li["data-badge"].to_i, li["data-earned"] == "true" ] }
  end

  it "0個のときは、目標をすべて見せて、ジャンル決めへ案内する" do
    get study_badges_path
    expect(badges).to eq(1 => false, 3 => false, 7 => false, 14 => false, 21 => false)
    expect(page.at_css("main a[href='#{new_study_genre_path}'], section a[href='#{new_study_genre_path}']").text).to include("ジャンルを決める")
  end

  it "0個でジャンルがあるときは、今日の記録へ案内する" do
    create(:study_genre, user: user)
    get study_badges_path
    expect(page.at_css("section a[href='#{new_study_log_path}']").text).to include("今日の記録を書く")
  end

  it "もらったバッジと、次のバッジまでの日数を見せる" do
    genre = create(:study_genre, user: user)
    4.times { |i| create(:study_log, user: user, study_genre: genre, date: Date.new(2027, 1, 1 + i)) }
    get study_badges_path
    expect(badges).to eq(1 => true, 3 => true, 7 => false, 14 => false, 21 => false)
    expect(page.at_css("[data-badge='7']").text).to include("あと3日")
    expect(page.at_css("section").text).not_to include("今日の記録を書く")
  end

  it "前にもらった2日のバッジは、持っている人にだけ見せる" do
    old = StudyBadge.create!(name: "2日学習記録達成!", description: "説明", icon: "icon2.png")
    user.user_study_badges.create!(study_badge: old, earned_at: Time.current)
    get study_badges_path
    expect(badges.keys).to eq([ 1, 2, 3, 7, 14, 21 ])
  end
end
