require 'rails_helper'

RSpec.describe "いいね", type: :request do
  let(:user) { create(:user) }
  let(:study_log) { create(:study_log) }

  it "ログインしていなければ、いいねできない" do
    expect { post study_log_study_like_path(study_log) }.not_to change(StudyLike, :count)
    expect(response).to redirect_to(new_user_session_path)
  end

  it "いいねすると、通知が届く。同じ投稿に2回はできない" do
    sign_in user
    study_log # 投稿したときのスタンプの通知は、数えない
    expect { 2.times { post study_log_study_like_path(study_log) } }.to change(study_log.study_likes, :count).by(1)
      .and have_broadcasted_to("notification_channel_#{study_log.user_id}").once
  end

  it "取り消せるのは、自分のいいねだけ" do
    StudyLike.create!(user: user, study_log: study_log)
    others = StudyLike.create!(user: create(:user), study_log: study_log)

    sign_in user
    expect { delete study_log_study_like_path(study_log) }.to change(StudyLike, :count).by(-1)
    expect(study_log.study_likes).to contain_exactly(others)
  end
end
