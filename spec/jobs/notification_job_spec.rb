require 'rails_helper'

RSpec.describe NotificationJob, type: :job do
  before { allow(ActionCable.server).to receive(:broadcast) }

  it "受け取る人の画面にだけ、届いたことを知らせる" do
    study_log = create(:study_log)
    notification = StudyComment.create!(user: create(:user), study_log: study_log, text: "すごい").notification
    described_class.new.perform(notification.id)
    expect(ActionCable.server).to have_received(:broadcast).once.with("notification_channel_#{study_log.user_id}", { id: notification.id })
  end

  it "届ける前に消えていたら、何もしない" do
    described_class.new.perform(0)
    expect(ActionCable.server).not_to have_received(:broadcast)
  end
end
