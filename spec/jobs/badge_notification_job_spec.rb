require 'rails_helper'

RSpec.describe BadgeNotificationJob, type: :job do
  let(:badge) { StudyBadge.create!(name: "初めての記録", description: "説明", icon: "icon.png") }
  let(:message) { "🎉 花子さんが「初めての記録」バッジを獲得しました！" }

  before { allow(ActionCable.server).to receive(:broadcast) }

  it "LINEで登録した人には、画面とLINEの両方に届ける" do
    user = create(:user, name: "花子", provider: "line", uid: "U123")
    expect(LINE_BOT_API).to receive(:push_message).with("U123", { type: "text", text: message })

    described_class.new.perform(badge.id, user.id)
    expect(ActionCable.server).to have_received(:broadcast).with("notification_channel_#{user.id}", { message: message })
  end

  it "LINE以外で登録した人には、画面にだけ届ける" do
    user = create(:user, name: "花子", provider: "github", uid: "123")
    expect(LINE_BOT_API).not_to receive(:push_message)

    described_class.new.perform(badge.id, user.id)
    expect(ActionCable.server).to have_received(:broadcast).with("notification_channel_#{user.id}", { message: message })
  end

  it "LINEに送れなくても、画面には届ける" do
    user = create(:user, name: "花子", provider: "line", uid: "U123")
    allow(LINE_BOT_API).to receive(:push_message).and_raise("接続できない")

    described_class.new.perform(badge.id, user.id)
    expect(ActionCable.server).to have_received(:broadcast).with("notification_channel_#{user.id}", { message: message })
  end
end
