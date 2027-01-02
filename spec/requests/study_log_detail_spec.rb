require "rails_helper"

RSpec.describe "投稿の詳細画面", type: :request do
  let(:user) { create(:user) }
  let(:study_genre) { create(:study_genre, user: user, name: "HyperText_Markup_Language") }
  let!(:study_log) { create(:study_log, user: user, study_genre: study_genre, content: "画像の表示", date: Date.new(2027, 1, 2)) }
  let(:question) { "どれですか？\nA. あ\nB. い\nC. う\nD. え\n正解: A" }

  def page
    Nokogiri::HTML(response.body)
  end

  def question_link
    get study_log_path(study_log)
    page.at_css("#question-link a")&.then { |link| [ link.text, link["href"] ] }
  end

  it "学習内容を見出しとタブ名に使い、日付とジャンルを出す。画像がなければ、画像の欄を出さない" do
    get study_log_path(study_log)
    expect(page.css("h1").map(&:text)).to eq([ "画像の表示" ])
    expect(page.at_css("title").text).to eq("画像の表示 | ProgramRoutineMate")
    expect(page.at_css("#study-log-date").text).to eq("2027年1月2日・HTML")
    expect(page.css("main article img").map { |image| image["src"] }).to all(include("default_user_icon"))
  end

  it "編集・削除・共有・AIの問題は、本人にだけ出す。いいねの件数は、だれにでも出す" do
    StudyLike.create!(study_log: study_log, user: create(:user))
    get study_log_path(study_log)
    expect(page.at_css("#likes").text.squish).to eq("1")
    expect(page.at_css("main").text).not_to match(/編集|削除|Xで共有|AIの問題/)
    expect(page.at_css("main").text).to include("コメントを投稿するには、ログインしてください")

    sign_in user
    get study_log_path(study_log)
    expect(page.at_css("main").text).to include("編集", "削除", "Xで共有", "AIの問題に挑戦する")
  end

  it "AIの問題のボタンは、まだ・途中・回答済みで行き先を変える" do
    sign_in user
    expect(question_link).to eq([ "AIの問題に挑戦する", new_study_log_study_challenge_path(study_log) ])

    challenge = study_log.study_challenges.create!(user_response: question)
    expect(question_link).to eq([ "AIの問題に答える", study_challenge_path(challenge) ])

    StudyAnswer.create!(study_challenge: challenge, user: user, user_answer: "A", correct_answer: "A")
    expect(question_link).to eq([ "AIの問題の結果を見る", result_study_log_study_challenge_study_answers_path(study_log, challenge) ])
  end

  it "コメントは古い順に並び、入力欄は自動で選ばれない" do
    StudyComment.create!(user: user, study_log: study_log, text: "後", created_at: 1.hour.ago)
    StudyComment.create!(user: user, study_log: study_log, text: "先", created_at: 2.hours.ago)
    sign_in user
    get study_log_path(study_log)
    expect(page.css("#study_comments-list p.whitespace-pre-wrap").map(&:text)).to eq(%w[先 後])
    expect(page.css("main [autofocus]")).to be_empty
  end

  it "一覧では、画像がない投稿にジャンルの絵を出し、絵のないジャンルは名前を出す" do
    get study_logs_path
    expect(page.at_css("[data-genre-image] img")["src"]).to include("genre_badges/html")

    study_genre.update_column(:name, "Kotlin")
    get study_logs_path
    expect(page.at_css("[data-genre-image]").text.strip).to eq("Kotlin")
  end
end
