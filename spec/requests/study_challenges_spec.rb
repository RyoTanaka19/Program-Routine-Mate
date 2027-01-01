require 'rails_helper'

RSpec.describe "StudyChallenges", type: :request do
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

  describe "POST /study_logs/:study_log_id/study_challenges" do
    context "OpenAiService.generate_question が問題文を返す場合" do
      before do
        allow(OpenAiService).to receive(:generate_question).and_return("問題文\n正解:A")
      end

      it "チャレンジが作成されリダイレクトされること" do
        post study_log_study_challenges_path(study_log)

        challenge = StudyChallenge.last
        expect(response).to redirect_to(study_challenge_path(challenge))
        follow_redirect!
        expect(response.body).to include("あなたに合った問題を出題しました！")
      end
    end

    context "OpenAiService.generate_question がnilを返す場合" do
      before do
        allow(OpenAiService).to receive(:generate_question).and_return(nil)
      end

      it "問題生成失敗のフラッシュとstudy_logsへリダイレクトされること" do
        post study_log_study_challenges_path(study_log)
        expect(response).to redirect_to(study_logs_path)
        follow_redirect!
        expect(response.body).to include("問題の生成に失敗しました。")
      end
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
