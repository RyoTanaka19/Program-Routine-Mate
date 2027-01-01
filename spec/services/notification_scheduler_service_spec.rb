require 'rails_helper'

RSpec.describe NotificationSchedulerService do
  it "開始と終了の時刻に、通知を予約する" do
    reminder = create(:study_reminder)
    described_class.new(reminder).schedule_all

    expect(ReminderNotificationJob).to have_been_enqueued.with(reminder.id, :start_time).at(reminder.start_time)
    expect(ReminderNotificationJob).to have_been_enqueued.with(reminder.id, :end_time).at(reminder.end_time)
  end

  it "過ぎた時刻の通知は予約しない" do
    reminder = create(:study_reminder)
    reminder.start_time = 1.minute.ago
    described_class.new(reminder).schedule_all

    expect(ReminderNotificationJob).to have_been_enqueued.once
  end
end
