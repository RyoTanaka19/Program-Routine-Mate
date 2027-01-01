require 'rails_helper'

RSpec.describe ReminderNotificationJob, type: :job do
  let(:start_time) { 1.day.from_now.change(hour: 9) }
  let(:user) { create(:user, provider: "line", uid: "U123") }
  let(:reminder) { create(:study_reminder, user: user, start_time: start_time, end_time: start_time + 1.hour) }

  before { allow(ActionCable.server).to receive(:broadcast) }

  {
    start_time: [ "学習が開始されました！開始時間: ", "09:00:00" ],
    end_time: [ "学習が終了しました！終了時間: ", "10:00:00" ]
  }.each do |type, (text, time)|
    it "#{type}になったら、本人の画面とLINEに届ける" do
      message = "#{text}#{start_time.strftime('%Y-%m-%d')} #{time}"
      expect(LINE_BOT_API).to receive(:push_message).with("U123", { type: "text", text: message })

      described_class.new.perform(reminder.id, type)
      expect(ActionCable.server).to have_received(:broadcast).with("notification_channel_#{user.id}", { message: message })
    end
  end

  it "LINE以外で登録した人には、LINEを送らない" do
    user.update!(provider: "google_oauth2", uid: "123")
    expect(LINE_BOT_API).not_to receive(:push_message)
    described_class.new.perform(reminder.id, "start_time")
  end

  it "予定が消えていたり、種類がちがったりしたら、何もしない" do
    expect(LINE_BOT_API).not_to receive(:push_message)
    described_class.new.perform(0, "start_time")
    described_class.new.perform(reminder.id, "other")
    expect(ActionCable.server).not_to have_received(:broadcast)
  end
end
