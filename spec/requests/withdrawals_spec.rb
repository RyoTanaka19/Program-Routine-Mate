require 'rails_helper'

RSpec.describe "退会", type: :request do
  let(:user) { create(:user, provider: nil, uid: nil) }

  def withdraw(target, **values)
    patch withdraw_user_path(target), params: { current_password: "password123" }.merge(values)
  end

  it "ログインしていなければ、退会できない" do
    target = user
    expect { withdraw(target) }.not_to change(User, :count)
    expect(response).to redirect_to(new_user_session_path)
  end

  it "本人の記録をすべて消し、ログアウトする" do
    genre = create(:study_genre, user: user)
    study_log = create(:study_log, user: user, study_genre: genre)
    other = create(:user)
    StudyComment.create!(user: other, study_log: study_log, text: "すごい")
    StudyLike.create!(user: other, study_log: study_log)
    create(:study_answer, user: user, study_challenge: create(:study_challenge, study_log: study_log))

    sign_in user
    withdraw(user)

    expect(response).to redirect_to(root_path)
    expect(User.all).to contain_exactly(other)
    [ StudyLog, StudyGenre, StudyComment, StudyLike, StudyChallenge, StudyAnswer, UserStudyBadge ].each do |model|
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

  it "現在のパスワードが違うと、退会できない" do
    sign_in user
    [ "wrong-password", "" ].each do |password|
      withdraw(user, current_password: password)
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("現在のパスワードが違います")
    end
    expect(User.exists?(user.id)).to be true
  end

  it "Googleで登録した人は、確認のチェックを入れると退会できる" do
    google_user = create(:user)
    sign_in google_user
    withdraw(google_user, current_password: nil, agreed: "0")
    expect(response.body).to include("確認のチェックを入れてください")
    expect(User.exists?(google_user.id)).to be true

    withdraw(google_user, agreed: "1")
    expect(User.exists?(google_user.id)).to be false
  end

  it "確認の画面を通さずに、退会することはできない" do
    sign_in user
    delete user_registration_path
    expect(response).to redirect_to(confirm_withdrawal_user_path(user))
    expect(User.exists?(user.id)).to be true
  end

  it "退会への入り口は、自分のマイページにだけある" do
    sign_in user
    link = "a[href='#{confirm_withdrawal_user_path(user)}']"
    get study_logs_path
    expect(Nokogiri::HTML(response.body).css(link)).to be_empty
    get user_path(user)
    expect(Nokogiri::HTML(response.body).css(link).size).to eq(1)
  end

  it "ほかの人が書いたコメントも消えることを、前もって伝える" do
    sign_in user
    get confirm_withdrawal_user_path(user)
    page = Nokogiri::HTML(response.body)
    expect(page.title).to eq("退会 | ProgramRoutineMate")
    expect(page.at_css("main").text).to include("自分の投稿に付いた、ほかの人のコメントといいね")
  end
end
