require 'rails_helper'

RSpec.describe StudyBadgeService do
  let(:user) { create(:user) }
  let(:study_genre) { create(:study_genre, user: user) }

  def record(date)
    create(:study_log, user: user, study_genre: study_genre, date: date)
  end

  it "記録した日数が1・2・3・5・7日になると、バッジが増える" do
    counts = (1..8).map do |day|
      record(Date.new(2027, 1, day))
      user.user_study_badges.count
    end
    expect(counts).to eq([ 1, 2, 3, 3, 4, 4, 5, 5 ])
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
