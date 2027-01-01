require 'rails_helper'

RSpec.describe "コメント", type: :request do
  let(:owner) { create(:user) }
  let(:user) { create(:user) }
  let(:study_log) { create(:study_log, user: owner) }

  def comment(text)
    post study_log_study_comments_path(study_log), params: { study_comment: { text: text } }
  end

  it "ログインしていなければ、コメントできない" do
    expect { comment("すごい") }.not_to change(StudyComment, :count)
    expect(response).to redirect_to(new_user_session_path)
  end

  context "ログインしているとき" do
    before { sign_in user }

    it "コメントすると、投稿した人への通知を予約する" do
      expect { comment("すごい") }.to change(study_log.study_comments, :count).by(1)
      expect(response).to redirect_to(study_log_path(study_log))
      expect(StudyComment.last).to have_attributes(user: user, text: "すごい")
      expect(NotificationJob).to have_been_enqueued.with(StudyComment.last.notification.id)
    end

    it "自分の投稿へのコメントは、通知しない" do
      own_log = create(:study_log, user: user)
      post study_log_study_comments_path(own_log), params: { study_comment: { text: "メモ" } }
      expect(own_log.study_comments.count).to eq(1)
      expect(StudyComment.last.notification).to be_nil
    end

    it "空のコメントは保存しない" do
      expect { comment("") }.not_to change(StudyComment, :count)
      expect(response).to have_http_status(:unprocessable_content)
      expect(Notification.where(source_type: "StudyComment")).to be_empty
    end

    it "自分のコメントは、直すことも消すこともできる" do
      study_comment = StudyComment.create!(user: user, study_log: study_log, text: "前")

      patch study_comment_path(study_comment), params: { study_comment: { text: "後" } }
      expect(study_comment.reload.text).to eq("後")

      expect { delete study_comment_path(study_comment) }.to change(StudyComment, :count).by(-1)
    end

    it "他人のコメントは、直すことも消すこともできない" do
      study_comment = StudyComment.create!(user: owner, study_log: study_log, text: "前")

      patch study_comment_path(study_comment), params: { study_comment: { text: "後" } }
      expect(study_comment.reload.text).to eq("前")

      expect { delete study_comment_path(study_comment) }.not_to change(StudyComment, :count)
    end
  end
end
