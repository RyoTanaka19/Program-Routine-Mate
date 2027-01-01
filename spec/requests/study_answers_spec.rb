require 'rails_helper'

RSpec.describe "StudyAnswers", type: :request do
  let(:user) { create(:user) }
  let(:study_log) { create(:study_log, user: user, study_genre: create(:study_genre, user: user)) }
  let!(:study_challenge) { create(:study_challenge, study_log: study_log, user_response: "1つ目の問題\n\nA. りんご\nB. みかん\nC. ぶどう\nD. もも\n正解: A", explanation: "りんごだからです") }
  let(:answer_path) { answer_study_log_study_challenge_study_answers_path(study_log, study_challenge) }
  let(:submit_path) { submit_answer_study_log_study_challenge_study_answers_path(study_log, study_challenge) }
  let(:result_path) { result_study_log_study_challenge_study_answers_path(study_log, study_challenge) }

  before { sign_in user }

  def score
    Nokogiri::HTML(response.body).text.gsub(/\s+/, "")[/\d+点\/\d+点/]
  end

  describe "回答の画面" do
    it "問題は出すが、正解は出さない" do
      get answer_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("1つ目の問題")
      expect(response.body).not_to include("正解: A")
      expect(response.body).not_to include("りんごだからです")
      main = Nokogiri::HTML(response.body).at_css("main")
      expect(main.css("label").map { |label| label.text.squish }).to eq([ "A. りんご", "B. みかん", "C. ぶどう", "D. もも" ])
      expect(main.text.scan("みかん").size).to eq(1)
    end
  end

  describe "回答を送る" do
    it "問題と一緒に作った解説を付けて保存し、結果の画面へ移る" do
      expect { post submit_path, params: { study_answer: { user_answer: "B" } } }.to change(StudyAnswer, :count).by(1)
      expect(response).to redirect_to(result_path)
      expect(StudyAnswer.last).to have_attributes(user: user, user_answer: "B", correct_answer: "A", explanation: "正解は「A. りんご」です。\n\nりんごだからです")
    end

    it "解説のない前の問題では、正解だけを伝える" do
      study_challenge.update!(explanation: nil)
      post submit_path, params: { study_answer: { user_answer: "A" } }
      expect(StudyAnswer.last.explanation).to eq("正解は「A. りんご」です。")
    end

    it "正解が分からない問題は、保存せず回答の画面へ戻る" do
      study_challenge.update!(user_response: "途中で切れた問題")
      expect { post submit_path, params: { study_answer: { user_answer: "A" } } }.not_to change(StudyAnswer, :count)
      expect(response).to redirect_to(answer_path)
    end

    it "A〜D以外は、保存しない" do
      [ "", "E", "自由な文章" ].each do |user_answer|
        expect { post submit_path, params: { study_answer: { user_answer: user_answer } } }.not_to change(StudyAnswer, :count)
        expect(response).to redirect_to(answer_path)
      end
    end

    it "ほかの人の問題には答えられない" do
      other = create(:study_challenge, user_response: "問題\n正解: A")
      expect { post submit_answer_study_log_study_challenge_study_answers_path(other.study_log, other), params: { study_answer: { user_answer: "A" } } }.not_to change(StudyAnswer, :count)
      expect(response).to redirect_to(study_logs_path)
    end
  end

  describe "結果の画面" do
    def answer(challenge, user_answer, correct_answer, **options)
      create(:study_answer, study_challenge: challenge, user: user, user_answer: user_answer,
                            correct_answer: correct_answer, explanation: "解説", **options)
    end

    let!(:other_challenge) { create(:study_challenge, study_log: study_log, user_response: "2つ目の問題\n正解: B") }

    it "答えていない問題は、点数に入れない" do
      answer(study_challenge, "A", "A")
      get result_path
      expect(score).to eq("1点/1点")
    end

    it "まちがえた問題は、点にならない" do
      answer(study_challenge, "A", "A")
      answer(other_challenge, "C", "B")
      get result_path
      expect(score).to eq("1点/2点")
    end

    it "同じ問題に何度か答えたら、いちばん新しい回答で採点する" do
      answer(study_challenge, "A", "A", created_at: 1.day.ago)
      answer(study_challenge, "C", "A")
      get result_path
      expect(score).to eq("0点/1点")
    end

    it "まだ答えていなければ、回答の画面へ移る" do
      get result_path
      expect(response).to redirect_to(answer_path)
    end
  end
end
