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

    before { allow(OpenAiService).to receive(:generate_question).and_return("問題文\n正解:A") }

    def make_question(log = new_log)
      post study_log_study_challenges_path(log)
    end

    it "作れたら、問題の画面へ移る" do
      make_question
      expect(response).to redirect_to(study_challenge_path(new_log.study_challenges.sole))
      follow_redirect!
      expect(response.body).to include("あなたに合った問題を出題しました！")
    end

    it "1つの記録につき、作れる問題は1つだけ" do
      make_question(study_log)
      expect(response).to redirect_to(study_challenge_path(study_challenge))
      expect(OpenAiService).not_to have_received(:generate_question)
    end

    it "1日5回まで。記録を消しても回数は戻らず、次の日にはまた作れる" do
      5.times do
        log = create(:study_log, user: user, study_genre: study_genre)
        make_question(log)
        log.destroy
      end
      expect(OpenAiService).to have_received(:generate_question).exactly(5).times

      make_question
      expect(response).to redirect_to(study_logs_path)
      expect(flash[:alert]).to include("1日5回まで")
      expect(OpenAiService).to have_received(:generate_question).exactly(5).times

      get new_study_log_study_challenge_path(new_log)
      expect(response.body).to include("また明日挑戦してください")
      expect(response.body).not_to include("はい、挑戦する")

      travel_to(1.day.from_now) { expect(user.reload.ai_questions_left).to eq(5) }
    end

    it "作れなかったときは、回数に入れない" do
      allow(OpenAiService).to receive(:generate_question).and_return(nil)
      make_question
      expect(response).to redirect_to(study_logs_path)
      follow_redirect!
      expect(response.body).to include("問題の生成に失敗しました。")
      expect(user.reload.ai_questions_left).to eq(5)
    end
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
