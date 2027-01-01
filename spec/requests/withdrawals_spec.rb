require 'rails_helper'

RSpec.describe "退会", type: :request do
  let(:user) { create(:user) }
  let(:sheets) { instance_double(GoogleSheetsService, append_withdrawal_reason: nil) }

  before { allow(GoogleSheetsService).to receive(:new).and_return(sheets) }

  def withdraw(target)
    patch withdraw_user_path(target), params: { user: { withdrawal_reason: "時間が取れない" } }
  end

  it "ログインしていなければ、退会できない" do
    target = user
    expect { withdraw(target) }.not_to change(User, :count)
    expect(response).to redirect_to(new_user_session_path)
  end

  it "本人の記録をすべて消し、ログアウトする" do
    genre = create(:study_genre, user: user)
    reminder = create(:study_reminder, user: user)
    study_log = create(:study_log, user: user, study_genre: genre, study_reminder: reminder)
    other = create(:user)
    StudyComment.create!(user: other, study_log: study_log, text: "すごい")
    StudyLike.create!(user: other, study_log: study_log)
    create(:study_answer, user: user, study_challenge: create(:study_challenge, study_log: study_log))

    sign_in user
    withdraw(user)

    expect(response).to redirect_to(root_path)
    expect(User.all).to contain_exactly(other)
    [ StudyLog, StudyGenre, StudyReminder, StudyComment, StudyLike, StudyChallenge, StudyAnswer, UserStudyBadge ].each do |model|
      expect(model.count).to eq(0), "#{model}が残っている"
    end

    get study_badges_path
    expect(response).to redirect_to(new_user_session_path)
  end

  it "ほかの人のアドレスを開いても、ほかの人は退会にならない" do
    other = create(:user)
    sign_in user
    withdraw(other)
    expect(User.exists?(other.id)).to be true
  end

  it "退会理由を外に記録できなくても、退会はできる" do
    allow(sheets).to receive(:append_withdrawal_reason).and_raise("接続できない")
    sign_in user
    withdraw(user)
    expect(User.exists?(user.id)).to be false
  end
end
