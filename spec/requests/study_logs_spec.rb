require 'rails_helper'

RSpec.describe "StudyLogs", type: :request do
  let(:user) { create(:user) }
  let(:study_genre) { create(:study_genre, user: user) }
  let(:study_log) { create(:study_log, user: user, study_genre: study_genre) }

  describe "GET /new" do
    context "ログインしている場合" do
      before { sign_in user }

      it "新規作成ページが表示される" do
        # ジャンルが存在することを担保
        study_genre
        get new_study_log_path
        expect(response).to have_http_status(:ok)
        expect(response.body).to include("form") # フォームが含まれるか簡易チェック
      end

      it "ジャンルがない場合はリダイレクトされる" do
        # ジャンルを作らずにアクセス
        get new_study_log_path
        expect(response).to redirect_to(new_study_genre_path)
        follow_redirect!
        expect(response.body).to include("ジャンルを先に設定してください")
      end
    end

    context "ログインしていない場合" do
      it "ログインページにリダイレクトされる" do
        get new_study_log_path
        expect(response).to redirect_to(new_user_session_path)
      end
    end
  end

  describe "POST /create" do
    before { sign_in user }

    context "有効なパラメータの場合" do
      let(:valid_params) do
        {
          study_log: {
            content: "学習内容",
            text: "詳細説明",
            study_genre_id: study_genre.id,
            date: Date.today
          }
        }
      end

      it "学習記録が作成される" do
        expect {
          post study_logs_path, params: valid_params
        }.to change(StudyLog, :count).by(1)

        expect(response).to redirect_to(new_study_log_study_challenge_path(StudyLog.last))
        follow_redirect!
        expect(response.body).to include("学習記録が作成されました")
      end
    end

    context "無効なパラメータの場合" do
      let(:invalid_params) do
        {
          study_log: {
            content: "", # contentは必須のはず
            study_genre_id: study_genre.id,
            date: Date.today
          }
        }
      end

      it "作成に失敗してnewテンプレートを再表示" do
        post study_logs_path, params: invalid_params
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("学習記録の作成に失敗しました")
      end
    end

    context "study_genre_idが無効な場合" do
      let(:params_with_invalid_genre) do
        {
          study_log: {
            content: "学習内容",
            study_genre_id: 999999, # 存在しないID
            date: Date.today
          }
        }
      end

      it "ジャンルを1つも設定していなければ、設定画面へ移る" do
        post study_logs_path, params: params_with_invalid_genre
        expect(response).to redirect_to(new_study_genre_path)
      end
    end
  end

  describe "記録をごまかせないこと" do
    before { sign_in user }
    let(:other_genre) { create(:study_genre) }

    def params(**changes)
      { study_log: { content: "内容", text: "学び", study_genre_id: study_genre.id }.merge(changes) }
    end

    it "ほかの人のジャンルを選んでも、自分のジャンルに入る" do
      study_genre
      post study_logs_path, params: params(study_genre_id: other_genre.id)
      expect(StudyLog.last.study_genre).to eq(study_genre)
    end

    it "編集で、ほかの人のジャンルには移せない" do
      patch study_log_path(study_log), params: params(study_genre_id: other_genre.id)
      expect(response).to have_http_status(:unprocessable_content)
      expect(study_log.reload.study_genre).to eq(study_genre)
    end

    it "ほかの人の予定は使えない" do
      reminder = create(:study_reminder)
      expect { post study_logs_path, params: params(study_reminder_id: reminder.id) }.not_to change(StudyLog, :count)
    end

    it "日付は、いつも投稿した日になる" do
      post study_logs_path, params: params(date: 1.year.from_now.to_date, total_study_time: 99_999)
      expect(StudyLog.last).to have_attributes(date: Time.zone.today, total_study_time: nil)
    end

    it "編集しても、日付は変わらない" do
      study_log.update!(date: 3.days.ago.to_date)
      patch study_log_path(study_log), params: params(date: Time.zone.today, content: "直した内容")
      expect(study_log.reload).to have_attributes(date: 3.days.ago.to_date, content: "直した内容")
    end
  end

  describe "GET /index" do
    let(:page) { Nokogiri::HTML(response.body) }

    it "ログインしていない人には、みんなの記録だけを出す" do
      create(:study_log, content: "配列の使い方")
      get study_logs_path
      expect(page.at_css("h1").text.strip).to eq("みんなの学習記録")
      expect(response.body).to include("配列の使い方")
      expect(response.body).not_to match(/21日チャレンジ|未ログイン/)
    end

    it "投稿が1件もなければ、次に進むボタンを出す" do
      StudyLog.destroy_all
      get study_logs_path
      expect(response.body).to include("まだ投稿がありません")
      expect(page.at_css("main a[href='#{new_user_registration_path}']")).to be_present
      expect(page.at_css("main a[href='#{new_user_session_path}']")).to be_present
    end

    it "検索の件数は、ページに分かれていても全部の数を出す" do
      12.times { |i| create(:study_log, user: user, study_genre: study_genre, content: "検索用#{i}") }
      get study_logs_path, params: { q: { content_cont: "検索用" } }
      expect(response.body).to include("検索結果: 12 件")

      get study_logs_path, params: { q: { content_cont: "どこにもない" } }
      expect(response.body).to include("検索結果がありません", "すべての投稿を見る")
      expect(response.body).not_to include("まだ投稿がありません")
    end

    it "検索条件が空・壊れているときは、普通の一覧を出す" do
      [ { q: "abc" }, { q: { content_cont: "", study_genre_name_eq: "" } }, { q: { unknown_eq: "1" } }, { q: { content_cont: [ "a" ] } } ].each do |query|
        get study_logs_path, params: query
        expect(response).to have_http_status(:ok), query.to_s
        expect(response.body).not_to include("検索結果")
      end
      get autocomplete_study_logs_path, params: { q: "abc" }
      expect(response).to have_http_status(:ok)
    end
  end

  describe "21日チャレンジ" do
    let(:challenger) { create(:user) }
    let(:genre) { create(:study_genre, user: challenger, name: "Ruby") }
    let(:card) { get study_logs_path; Nokogiri::HTML(response.body).at_css("#challenge") }

    before { sign_in challenger }

    def record(*days_ago)
      days_ago.each { |days| create(:study_log, user: challenger, study_genre: genre, date: days.days.ago.to_date) }
    end

    it "ジャンルがなければ、決める画面へ案内する" do
      expect(card.at_css("a")["href"]).to eq(new_study_genre_path)
    end

    it "同じ日は1日と数え、休んでも減らず、マスから記録を開ける" do
      record(9, 5, 5)
      expect(card.text).to include("Ruby", "2日目", "あと19日", "今日の記録はまだです")
      expect(card.css("li").size).to eq(21)
      expect(card.css("li a").map { |a| a["href"] }).to eq([ *challenger.study_logs.order(:date, :id).uniq(&:date).map { |log| study_log_path(log) }, new_study_log_path ])
    end

    it "今日の記録を書いたら、そのことを伝える" do
      record(0)
      expect(card.text).to include("1日目", "あと20日", "今日の記録ができました")
      expect(card.text).not_to include("今日の記録を書く")
    end

    it "21日たまったら、次のジャンルへ案内する" do
      record(*1..22)
      expect(card.text).to include("21日達成")
      expect(card.css("li a").size).to eq(21)
      expect(card.at_css("a[href='#{new_study_genre_path}']")).to be_present
    end
  end

  describe "DELETE /destroy" do
    before { sign_in user }
    let!(:study_log) { create(:study_log, user: user, study_genre: study_genre) }

    it "学習記録を削除できる" do
      expect {
        delete study_log_path(study_log)
      }.to change(StudyLog, :count).by(-1)
      expect(response).to redirect_to(study_logs_path)
      follow_redirect!
      expect(response.body).to include("学習記録の削除をしました")
    end
  end
end
