require 'rails_helper'

RSpec.describe CommentNotificationJob, type: :job do
  it "投稿した人に、誰がどの記録にコメントしたかを届ける" do
    study_log = create(:study_log, content: "配列")
    study_comment = StudyComment.create!(user: create(:user, name: "太郎"), study_log: study_log, text: "すごい")

    expect(ActionCable.server).to receive(:broadcast)
      .with("notification_channel_#{study_log.user_id}", { message: "太郎さんがあなたの学習記録「配列」にコメントしました！" })
    described_class.new.perform(study_comment.id)
  end

  it "届ける前にコメントが消えていたら、何もしない" do
    expect(ActionCable.server).not_to receive(:broadcast)
    described_class.new.perform(0)
  end
end
