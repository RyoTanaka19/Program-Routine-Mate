require 'rails_helper'

RSpec.describe "StudyAnswers", type: :request do
  let(:user) { create(:user) }
  let(:study_log) { create(:study_log, user: user, study_genre: create(:study_genre, user: user)) }
  let!(:study_challenge) { create(:study_challenge, study_log: study_log, user_response: "1つ目の問題\n\nA. りんご\nB. みかん\nC. ぶどう\nD. もも\n正解: A", explanation: "りんごだからです") }
  let(:answer_path) { study_challenge_path(study_challenge) }
  let(:submit_path) { submit_answer_study_log_study_challenge_study_answers_path(study_log, study_challenge) }
  let(:result_path) { result_study_log_study_challenge_study_answers_path(study_log, study_challenge) }

  before { sign_in user }

  def page
    Nokogiri::HTML(response.body)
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

  it "前の回答の画面を開いても、問題の画面へ移る" do
    get answer_study_log_study_challenge_study_answers_path(study_log, study_challenge)
    expect(response).to redirect_to(answer_path)
  end

  it "問題文の中のコードを、文章と分けて見せる" do
    study_challenge.update!(user_response: "次のリンクを押すと、どうなりますか？\n<a href=\"/a\">見本</a>\n\nA. 開く\nB. 閉じる\nC. 消える\nD. 止まる\n正解: A")
    get answer_path
    question = Nokogiri::HTML(response.body).at_css("#question")
    expect(question.css("p").map(&:text)).to eq([ "次のリンクを押すと、どうなりますか？" ])
    expect(question.css("code").map(&:text)).to eq([ "<a href=\"/a\">見本</a>" ])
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

    def choices
      page.css("#choices li").map { |choice| choice.text.squish }
    end

    it "正解と、自分の回答に印を付け、解説を見せる" do
      answer(study_challenge, "C", "A")
      get result_path
      expect(page.at_css("#result").text.strip).to eq("不正解")
      expect(choices).to eq([ "✓ 正解 A. りんご", "B. みかん", "✕ あなたの回答 C. ぶどう", "D. もも" ])
      expect(page.at_css("#explanation").text).to include("解説")
      expect(page.at_css("main a[href='#{answer_path}']").text).to eq("もう一度解く")
      expect(page.text).not_to include("正答率")
    end

    it "同じ問題に何度か答えたら、いちばん新しい回答の結果を見せる" do
      answer(study_challenge, "C", "A", created_at: 1.day.ago)
      answer(study_challenge, "A", "A")
      get result_path
      expect(page.at_css("#result").text.strip).to eq("正解")
      expect(choices.first).to eq("✓ 正解 あなたの回答 A. りんご")
      expect(page.at_css("main").text).not_to include("もう一度解く")
    end

    it "一覧から開いたときは、選んだ回答の結果を見せる。ほかの人の回答は開けない" do
      old = answer(study_challenge, "C", "A", created_at: 1.day.ago)
      answer(study_challenge, "A", "A")
      others = create(:study_answer, study_challenge: study_challenge, user: create(:user), user_answer: "B", correct_answer: "A")
      get study_answers_path
      get page.at_css("[data-answer='#{old.id}'] a")["href"]
      expect(page.at_css("#result").text.strip).to eq("不正解")

      get result_study_log_study_challenge_study_answers_path(study_log, study_challenge, answer: others.id)
      expect(page.at_css("#result").text.strip).to eq("正解")
    end

    it "解説では、選択肢の印で分かる正解をくり返さない" do
      post submit_path, params: { study_answer: { user_answer: "B" } }
      get result_path
      expect(page.at_css("#explanation li").text).to eq("りんごだからです")

      study_challenge.update!(explanation: nil)
      post submit_path, params: { study_answer: { user_answer: "B" } }
      get result_path
      expect(page.at_css("#explanation li").text).to eq("正解は「A. りんご」です。")
    end

    it "解説は1文ずつに分け、1文目を太字にする" do
      study_challenge.update!(explanation: "altは「代わり。言葉」です。見えないとき（通信が遅い。など）に出ます！\nsrcは場所です")
      post submit_path, params: { study_answer: { user_answer: "B" } }
      get result_path
      expect(page.css("#explanation li").map(&:text)).to eq([ "altは「代わり。言葉」です。", "見えないとき（通信が遅い。など）に出ます！", "srcは場所です" ])
      expect(page.css("#explanation li.font-bold").size).to eq(1)
    end

    it "一覧には、問題文のコードを出さない。前の場所からも開ける" do
      study_challenge.update!(user_response: "どうなりますか？\n\n<a href=\"/a\">見本</a>\n\nA. 開く\nB. 閉じる\nC. 消える\nD. 止まる\n正解: A")
      answer(study_challenge, "A", "A")
      get "/study_logs/#{study_log.id}/study_challenges/#{study_challenge.id}/study_answers/history"
      expect(response).to redirect_to("/study_answers")
      follow_redirect!
      expect(page.at_css("[data-answer]").text).to include("どうなりますか？")
      expect(page.at_css("[data-answer]").text).not_to include("見本")
    end

    it "過去の回答を、自分の分だけ新しい順に並べる" do
      get study_answers_path
      expect(page.text).to include("まだ回答がありません")

      old = answer(study_challenge, "C", "A", created_at: 1.day.ago)
      new = answer(study_challenge, "A", "A")
      create(:study_answer, study_challenge: create(:study_challenge, user_response: "ほかの人の問題\n正解: A"), user: create(:user))
      get study_answers_path
      cards = page.css("[data-answer]")
      expect(cards.map { |card| card["data-answer"].to_i }).to eq([ new.id, old.id ])
      expect(cards.last.text.squish).to include("不正解", "あなたの回答：C. ぶどう", "正解：A. りんご")
    end

    it "まだ答えていなければ、回答の画面へ移る" do
      get result_path
      expect(response).to redirect_to(answer_path)
    end
  end
end
