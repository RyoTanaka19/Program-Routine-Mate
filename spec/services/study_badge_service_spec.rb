require 'rails_helper'

RSpec.describe StudyBadgeService do
  let(:user) { create(:user) }
  let(:study_genre) { create(:study_genre, user: user, name: "Ruby") }

  def record(date)
    create(:study_log, user: user, study_genre: study_genre, date: date)
  end

  it "記録した日数が1・3・7・14・21日になると、バッジが増える" do
    counts = (1..22).map do |day|
      record(Date.new(2027, 1, day))
      user.user_study_badges.count
    end
    expect(counts).to eq([ 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 3, 3, 3, 4, 4, 4, 4, 4, 4, 4, 5, 5 ])
  end

  it "休んだ日があっても、記録した日数で数える" do
    [ 1, 5, 20 ].each { |day| record(Date.new(2027, 1, day)) }
    expect(user.study_badges.pluck(:name)).to contain_exactly("初めての学習記録達成!", "3日学習記録達成!")
  end

  it "ちがうジャンルの日数は、合計しない" do
    other = create(:study_genre, user: user, name: "PHP_(プログラミング言語)")
    2.times { |i| record(Date.new(2027, 1, 1 + i)) }
    2.times { |i| create(:study_log, user: user, study_genre: other, date: Date.new(2027, 1, 3 + i)) }
    expect(user.study_badges.count).to eq(1)
  end

  it "前の作りのバッジを持つ人にも、二重に渡さない" do
    old = StudyBadge.create!(name: "初めての学習記録達成!", description: "前の説明", icon: "icon.png")
    user.user_study_badges.create!(study_badge: old, earned_at: Time.current)
    record(Date.new(2027, 1, 1))
    expect(user.study_badges).to contain_exactly(old)
  end

  it "同じ日に何度記録しても、バッジも通知も増えない" do
    3.times { record(Date.new(2027, 1, 1)) }
    expect(user.study_badges.count).to eq(1)
    expect(BadgeNotificationJob).to have_been_enqueued.once.with(user.study_badges.first.id, user.id)
  end

  it "ほかの人と同じバッジを使い回す" do
    record(Date.new(2027, 1, 1))
    expect { create(:study_log) }.not_to change(StudyBadge, :count)
  end
end
