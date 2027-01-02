require 'rails_helper'

RSpec.describe "スタンプとバッジ", type: :request do
  let(:user) { create(:user) }

  before { sign_in user }

  def page
    Nokogiri::HTML(response.body)
  end

  def badges
    page.css("#current_badges [data-badge]").to_h { |li| [ li["data-badge"].to_i, li["data-earned"] == "true" ] }
  end

  it "0個のときは、目標をすべて見せて、ジャンル決めへ案内する" do
    get study_badges_path
    expect(badges).to eq(1 => false, 3 => false, 7 => false, 14 => false, 21 => false)
    expect(page.at_css("main a[href='#{new_study_genre_path}'], section a[href='#{new_study_genre_path}']").text).to include("ジャンルを決める")
  end

  it "0個でジャンルがあるときは、本日の記録へ案内する" do
    create(:study_genre, user: user)
    get study_badges_path
    expect(page.at_css("section a[href='#{new_study_log_path}']").text).to include("本日の記録を書く")
  end

  it "もらったバッジと、次のバッジまでの日数を見せる" do
    genre = create(:study_genre, user: user)
    4.times { |i| create(:study_log, user: user, study_genre: genre, date: Date.new(2027, 1, 1 + i)) }
    get study_badges_path
    expect(badges).to eq(1 => true, 3 => true, 7 => false, 14 => false, 21 => false)
    expect(page.at_css("[data-badge='7']").text).to include("あと3日")
    expect(page.title).to eq("スタンプとバッジ | ProgramRoutineMate")
    expect(page.at_css("#current_badges").text.squish).to include("#{genre.display_name}：4日目", "次のスタンプまで、あと3日")
  end

  it "前にもらった2日のバッジは、持っている人にだけ見せる" do
    old = StudyBadge.create!(name: "2日達成", description: "説明", icon: "icon2.png")
    user.user_study_badges.create!(study_badge: old, study_genre: create(:study_genre, user: user), earned_at: Time.current)
    get study_badges_path
    expect(badges.keys).to eq([ 1, 2, 3, 7, 14, 21 ])
  end

  it "本日の記録がまだなら、書くボタンをいつも出す" do
    genre = create(:study_genre, user: user)
    create(:study_log, user: user, study_genre: genre, date: Time.zone.yesterday)
    get study_badges_path
    expect(page.at_css("#current_badges a[href='#{new_study_log_path}']")).to be_present

    create(:study_log, user: user, study_genre: genre, date: Time.zone.today)
    get study_badges_path
    expect(page.at_css("#current_badges a")).to be_nil
    expect(page.at_css("#current_badges").text).to include("本日の記録ができました")
  end

  it "21日達成したら次のジャンルへ案内し、次のジャンルでは1日目からもらえる。前のバッジも残る" do
    first = create(:study_genre, user: user, name: "HyperText_Markup_Language", created_at: 2.months.ago)
    21.times { |i| create(:study_log, user: user, study_genre: first, date: 30.days.ago.to_date + i) }
    get study_badges_path
    expect(page.at_css("#current_badges").text).to include("21日達成！", "スタンプもバッジもそろいました")
    expect(page.at_css("#current_badges a[href='#{new_study_genre_path}']").text).to include("次のジャンルを決める")

    second = create(:study_genre, user: user, name: "Ruby")
    create(:study_log, user: user, study_genre: second, date: Time.zone.today)
    get study_badges_path
    expect(badges).to eq(1 => true, 3 => false, 7 => false, 14 => false, 21 => false)
    past = page.at_css("[data-past-genre='#{first.id}']")
    expect(past.text).to include("HTML")
    expect(past.css("[data-earned='true']").size).to eq(5)
    expect(user.notifications.newest.first.message).to eq("Rubyの「はじめの一歩」スタンプを獲得しました！")
  end

  it "21日達成のバッジは、ジャンルの絵で見せ、絵のない前のジャンルは名前を出す" do
    genre = create(:study_genre, user: user, name: "Ruby")
    get study_badges_path
    badge = page.at_css("[data-badge='21']")
    expect(badge.at_css("[data-genre-mark] img")["src"]).to include("genre_badges/ruby")
    expect(badge.text.squish).to include("Ruby 21日達成", "あと21日")
    expect(page.at_css("[data-badge='14'] [data-genre-mark]")).to be_nil

    genre.update_column(:name, StudyGenre::RETIRED_GENRES["Go"])
    get study_badges_path
    expect(page.at_css("[data-badge='21'] [data-genre-mark]").text.strip).to eq("Go")
  end

  it "どのジャンルにも、絵を用意している" do
    expect(GenreBadge::IMAGES.keys).to match_array(StudyGenre::GENRES.keys)
    GenreBadge::IMAGES.each_value { |name| expect(Rails.root.join("app/assets/images/genre_badges/#{name}.svg")).to exist }
  end

  it "マイページには、21日達成したジャンルだけを並べ、ほかの人も見られる" do
    ruby = create(:study_genre, user: user, name: "Ruby", created_at: 2.months.ago)
    20.times { |i| create(:study_log, user: user, study_genre: ruby, date: 30.days.ago.to_date + i) }
    get user_path(user)
    expect(page.at_css("#achieved_genres")).to be_nil

    create(:study_log, user: user, study_genre: ruby, date: Time.zone.today)
    create(:study_genre, user: user, name: "Java")
    sign_in create(:user)
    get user_path(user)
    expect(page.css("#achieved_genres li").map { |li| li.text.strip }).to eq([ "Ruby" ])
  end
end
