require 'rails_helper'

RSpec.describe "StudyChallenges", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user) }
  let(:study_genre) { create(:study_genre, user: user) }
  let(:study_log) { create(:study_log, user: user, study_genre: study_genre) }
  let!(:study_challenge) { create(:study_challenge, study_log: study_log, user_response: "配列の問題\n正解: A") }

  before do
    sign_in user
  end

  describe "GET /study_logs/:study_log_id/study_challenges/new" do
    it "レスポンスが成功すること" do
      get new_study_log_study_challenge_path(study_log)
      expect(response).to have_http_status(:ok)
    end
  end

  describe "AIに問題を作ってもらう" do
    let(:new_log) { create(:study_log, user: user, study_genre: study_genre) }

    before { allow(QuestionMaker).to receive(:call).and_return({ user_response: "問題文\n正解: A", explanation: "解説です" }) }

    def make_question(log = new_log)
      post study_log_study_challenges_path(log)
    end

    it "作れたら、問題の画面へ移る" do
      make_question
      expect(response).to redirect_to(study_challenge_path(new_log.study_challenges.sole))
      expect(new_log.study_challenges.sole.explanation).to eq("解説です")
      follow_redirect!
      expect(response.body).to include("あなたに合った問題を出題しました！")
    end

    it "1つの記録につき、作れる問題は1つだけ" do
      make_question(study_log)
      expect(response).to redirect_to(study_challenge_path(study_challenge))
      expect(QuestionMaker).not_to have_received(:call)
    end

    it "1日5回まで。記録を消しても回数は戻らず、次の日にはまた作れる" do
      5.times do
        log = create(:study_log, user: user, study_genre: study_genre)
        make_question(log)
        log.destroy
      end
      expect(QuestionMaker).to have_received(:call).exactly(5).times

      make_question
      expect(response).to redirect_to(study_logs_path)
      expect(flash[:alert]).to include("1日5回まで")
      expect(QuestionMaker).to have_received(:call).exactly(5).times

      get new_study_log_study_challenge_path(new_log)
      expect(response.body).to include("また明日挑戦してください")
      expect(response.body).not_to include("はい、挑戦する")

      travel_to(1.day.from_now) { expect(user.reload.ai_questions_left).to eq(5) }
    end

    it "作れなかったときは、回数に入れない" do
      allow(QuestionMaker).to receive(:call).and_return(nil)
      make_question
      expect(response).to redirect_to(study_logs_path)
      follow_redirect!
      expect(response.body).to include("問題の生成に失敗しました。")
      expect(user.reload.ai_questions_left).to eq(5)
    end
  end

  describe "数日前の記録の復習" do
    before { allow(QuestionMaker).to receive(:call).and_return({ user_response: "復習の問題文\n正解: B", explanation: "解説です" }) }

    def log_from(days)
      create(:study_log, user: user, study_genre: study_genre, content: "#{days}日前の内容", date: days.days.ago.to_date)
    end

    def review_card
      get study_logs_path
      Nokogiri::HTML(response.body).at_css("[data-review]")
    end

    it "3〜7日前の記録だけを、古いものからすすめる" do
      log_from(2)
      log_from(8)
      expect(review_card).to be_nil
      log_from(3)
      log_from(7)
      expect(review_card.text).to include("7日前に学んだ「7日前の内容」、覚えていますか？")
    end

    it "記録した直後の問題があっても、ちがう問題を1日1問だけ出す" do
      log = log_from(5)
      other = log_from(4)
      create(:study_challenge, study_log: log, user_response: "前の問題文\n正解: A")

      post study_log_study_challenges_path(log, review: 1)
      review = log.study_challenges.reviews.sole
      expect(response).to redirect_to(study_challenge_path(review))
      expect(QuestionMaker).to have_received(:call).with(log)
      expect(user.reload.ai_questions_left).to eq(4)

      # 答えるまでは続きから。もう一度押しても、作り直さない
      expect(review_card["data-review"]).to eq(log.id.to_s)
      post study_log_study_challenges_path(log, review: 1)
      expect(response).to redirect_to(study_challenge_path(review))

      review.study_answers.create!(user: user, user_answer: "B", correct_answer: "B", explanation: "解説")
      expect(review_card).to be_nil
      post study_log_study_challenges_path(other, review: 1)
      expect(flash[:alert]).to include("今はできません")
      expect(QuestionMaker).to have_received(:call).once

      travel_to(1.day.from_now) { expect(user.study_log_to_review).to eq(other) }
    end

    it "すすめていない記録は、復習にできない" do
      post study_log_study_challenges_path(log_from(1), review: 1)
      expect(response).to redirect_to(study_logs_path)
      expect(QuestionMaker).not_to have_received(:call)
    end

    it "その日のAIの回数を使い切っていたら、すすめない" do
      log_from(3)
      5.times { user.count_ai_question! }
      expect(review_card).to be_nil
    end
  end

  it "問題に挑戦しないときは「本日はここまで」で終えられる" do
    get new_study_log_study_challenge_path(study_log)
    expect(response.body).to include("本日はここまで", "本日は、あと5回挑戦できます")
  end

  describe "GET /study_challenges/:id" do
    it "showページが成功し質問文が表示されること" do
      get study_challenge_path(study_challenge)

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("配列の問題")
      expect(response.body).not_to include("正解: A")
    end
  end
end
