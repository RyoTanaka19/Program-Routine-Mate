require 'rails_helper'

RSpec.describe LikeNotificationJob, type: :job do
  let(:owner) { create(:user) }
  let(:liker) { create(:user, name: "いいねした人") }
  let(:study_log) { create(:study_log, user: owner, content: "配列") }

  it "投稿した人に、誰がどの記録にいいねしたかを届ける" do
    expect(ActionCable.server).to receive(:broadcast).with(
      "notification_channel_#{owner.id}",
      {
        message: "いいねした人さんがあなたの学習記録「配列」にいいねしました！",
        type: "like",
        sender_id: liker.id,
        study_log_id: study_log.id
      }
    )

    described_class.new.perform(study_log.id, liker.id)
  end

  it "自分でいいねしたときは届けない" do
    expect(ActionCable.server).not_to receive(:broadcast)

    described_class.new.perform(study_log.id, owner.id)
  end
end
