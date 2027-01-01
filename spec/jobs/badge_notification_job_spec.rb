require 'rails_helper'

RSpec.describe BadgeNotificationJob, type: :job do
  let(:badge) { StudyBadge.create!(name: "初めての記録", description: "説明", icon: "icon.png") }
  let(:message) { "🎉 花子さんが「初めての記録」バッジを獲得しました！" }

  before { allow(ActionCable.server).to receive(:broadcast) }

  it "本人の画面に届ける" do
    user = create(:user, name: "花子")
    described_class.new.perform(badge.id, user.id)
    expect(ActionCable.server).to have_received(:broadcast).with("notification_channel_#{user.id}", { message: message })
  end
end
