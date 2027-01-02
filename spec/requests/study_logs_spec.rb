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

    it "日付は、いつも投稿した日になる" do
      post study_logs_path, params: params(date: 1.year.from_now.to_date)
      expect(StudyLog.last).to have_attributes(date: Time.zone.today)
    end

    it "編集しても、日付は変わらない" do
      study_log.update!(date: 3.days.ago.to_date)
      patch study_log_path(study_log), params: params(date: Time.zone.today, content: "直した内容")
      expect(study_log.reload).to have_attributes(date: 3.days.ago.to_date, content: "直した内容")
    end

    it "編集画面のキャンセルと、保存したあとは、詳細画面に戻る。新しい投稿にはキャンセルを出さない" do
      get edit_study_log_path(study_log)
      expect(Nokogiri::HTML(response.body).at_css("#study-log-form a[href='#{study_log_path(study_log)}']").text).to eq("キャンセル")
      patch study_log_path(study_log), params: params(content: "直した内容")
      expect(response).to redirect_to(study_log_path(study_log))

      get new_study_log_path
      expect(Nokogiri::HTML(response.body).at_css("#study-log-form").text).not_to include("キャンセル")
    end
  end

  describe "GET /index" do
    let(:page) { Nokogiri::HTML(response.body) }

    it "ログインしていない人には、みんなの記録だけを出す" do
      create(:study_log, content: "配列の使い方")
      get study_logs_path
      expect(page.at_css("h1").text.strip).to eq("投稿一覧")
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

    it "1ページに12件を並べ、コメントの件数から、詳細画面のコメントへ進める" do
      logs = Array.new(13) { |i| create(:study_log, user: user, study_genre: study_genre, created_at: i.minutes.ago) }
      2.times { StudyComment.create!(user: create(:user), study_log: logs[1], text: "すごい") }
      get study_logs_path
      expect(page.at_css("title").text).to eq("投稿一覧 | ProgramRoutineMate")
      expect(page.css("main article [data-comment-count]").map { |link| link["data-comment-count"].to_i }).to eq([ 0, 2, *Array.new(10, 0) ])
      expect(page.css("main article [data-comment-count]")[1]["href"]).to eq(study_log_path(logs[1], anchor: "comments"))
    end

    it "検索の件数は、ページに分かれていても全部の数を出す" do
      13.times { |i| create(:study_log, user: user, study_genre: study_genre, content: "検索用#{i}") }
      get study_logs_path, params: { q: { content_cont: "検索用" } }
      expect(response.body).to include("検索結果: 13 件")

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
      expect(card.text).to include("Ruby", "2日目", "あと19日", "本日の記録はまだです")
      expect(card.css("li").size).to eq(21)
      expect(card.css("li a").map { |a| a["href"] }).to eq([ *challenger.study_logs.order(:date, :id).uniq(&:date).map { |log| study_log_path(log) }, new_study_log_path ])
    end

    it "本日の記録を書いたら、そのことを伝える" do
      record(0)
      expect(card.text).to include("1日目", "あと20日", "本日の記録ができました")
      expect(card.text).not_to include("本日の記録を書く")
    end

    it "次のスタンプ（21日はバッジ）までの日数を出し、その画面へ進める" do
      { 0 => 1, 1 => 2, 3 => 4, 6 => 1, 7 => 7, 14 => 7, 20 => 1 }.each do |days, left|
        genre.study_logs.destroy_all
        genre.user_study_badges.destroy_all
        record(*1..days)
        get study_logs_path
        link = Nokogiri::HTML(response.body).at_css("#challenge #next_badge")
        expect(link.text.strip).to eq("次の#{days < 14 ? "スタンプ" : "バッジ"}まで、あと#{left}日")
        expect(link["href"]).to eq(study_badges_path)
      end
    end

    it "21日たまったら、次のジャンルへ案内する" do
      record(*1..22)
      expect(card.text).to include("21日達成")
      expect(card.at_css("#next_badge")).to be_nil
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

  it "投稿画面のジャンルは、ふだんの呼び名で出す" do
    user = create(:user)
    create(:study_genre, user: user, name: "HyperText_Markup_Language")
    sign_in user
    get new_study_log_path
    expect(Nokogiri::HTML(response.body).css("#study_log_study_genre_id option").map(&:text)).to eq([ "HTML" ])
  end

  describe "書いている間にログインが切れたとき" do
    let(:params) { { study_log: { content: "表", text: "分かった", study_genre_id: study_genre.id } } }

    def page
      Nokogiri::HTML(response.body)
    end

    # テストでは省いている「本人の画面から送られたか」の確認を、本番と同じように行う
    around do |example|
      ActionController::Base.allow_forgery_protection = true
      example.run
    ensure
      ActionController::Base.allow_forgery_protection = false
    end

    it "ログイン画面へ案内し、ログインすると投稿画面に戻す" do
      expect { post study_logs_path, params: params }.not_to change(StudyLog, :count)
      expect(response).to redirect_to(new_user_session_path)
      follow_redirect!
      expect(response.body).to include("ログインが切れました。ログインすると、書いた内容が戻ります。")

      token = page.at_css("main form input[name=authenticity_token]")["value"]
      post user_session_path, params: { authenticity_token: token, user: { email: user.email, password: user.password } }
      expect(response).to redirect_to(new_study_log_path(restore: 1))
    end

    it "編集していたときは、その記録の編集画面に戻す" do
      patch study_log_path(study_log), params: params
      expect(response).to redirect_to(new_user_session_path)
      expect(session["user_return_to"]).to eq(edit_study_log_path(study_log, restore: 1))
      expect(study_log.reload.content).not_to eq("表")
    end

    it "別のタブでログインし直していたときは、投稿画面に戻して、もう一度送ってもらう" do
      sign_in user
      expect { post study_logs_path, params: params }.not_to change(StudyLog, :count)
      expect(response).to redirect_to(new_study_log_path(restore: 1))
      follow_redirect!
      expect(page.at_css("#study-log-form")["data-draft-restore-value"]).to eq("true")
      expect(page.at_css("#study-log-form")["data-draft-owner-value"]).to eq(user.id.to_s)
    end
  end

  describe "ジャンルの選び間違い" do
    it "新しい投稿は今のジャンル、編集は元のジャンルを基準に知らせる" do
      study_log
      build(:study_genre, user: user, name: "PHP").save!(validate: false) # 21日続けたあとに決めた、次のジャンル
      sign_in user
      get new_study_log_path
      notice = Nokogiri::HTML(response.body).at_css("[data-controller=genre-notice]")
      expect(notice["data-genre-notice-text-value"]).to start_with("今のジャンルは「PHP」です。")
      expect(notice.at_css("option[selected]").text).to eq("PHP")
      get edit_study_log_path(study_log)
      notice = Nokogiri::HTML(response.body).at_css("[data-controller=genre-notice]")
      expect(notice["data-genre-notice-usual-value"]).to eq(study_genre.id.to_s)
    end
  end

  describe "投稿の入力欄" do
    include ActiveSupport::Testing::TimeHelpers

    def page
      Nokogiri::HTML(response.body)
    end

    before do
      study_genre
      sign_in user
    end

    def params(**changes)
      { study_log: { content: "内容", text: "学び", study_genre_id: study_genre.id }.merge(changes) }
    end

    # 横1000・縦700の画像
    def upload(name: "code.png", type: "image/png", width: 1000)
      path = Rails.root.join("tmp/upload_spec_#{name}").to_s
      MiniMagick.convert { |c| c.size("#{width}x700") << "xc:green" << "png:#{path}" }
      Rack::Test::UploadedFile.new(path, type, original_filename: name)
    end

    it "見出しと、本日の日付を見せる" do
      travel_to(Time.zone.local(2027, 1, 1, 12)) { get new_study_log_path }
      expect(page.title).to eq("本日の学習を記録する | ProgramRoutineMate")
      expect(page.at_css("h1").text).to eq("本日の学習を記録する")
      expect(page.at_css("main").text).to include("2027年1月1日（金）")
      expect(page.css("main [required]").map { |field| field["name"] }).to eq([ "study_log[content]", "study_log[text]" ])
      expect(page.at_css("main input[type=file]")["accept"]).to eq("image/jpeg,image/png,image/gif")

      get edit_study_log_path(study_log)
      expect(page.title).to eq("学習の記録を編集する | ProgramRoutineMate")
    end

    it "文字数の上限を超えると保存せず、欄のすぐ下で知らせて、入力した内容を残す" do
      expect { post study_logs_path, params: params(content: "あ" * 101, text: "い" * 2001) }.not_to change(StudyLog, :count)
      errors = page.css("main form p[role=alert]").map(&:text).reject(&:empty?)
      expect(errors).to contain_exactly(start_with("学習内容は100文字以内"), start_with("学んだことは2000文字以内"))
      expect(page.at_css("main input[name='study_log[content]']")["value"]).to eq("あ" * 101)

      # 改行は、画面と同じように1文字と数える
      expect { post study_logs_path, params: params(text: "い\r\n" * 1000) }.to change(StudyLog, :count).by(1)
    end

    it "上限を決める前の長い記録も、ほかの欄は直せる" do
      study_log.update_columns(text: "い" * 3000)
      patch study_log_path(study_log), params: params(content: "直した内容", text: "い" * 3000)
      expect(study_log.reload.content).to eq("直した内容")
    end

    it "画像は読める大きさで残し、保存できなかったときは元の画像を消さず、保存すると外れる" do
      allow_any_instance_of(StudyLogsImageUploader).to receive(:enable_processing).and_return(true)
      post study_logs_path, params: params(image: upload)
      log = StudyLog.last
      expect(MiniMagick::Image.open(log.image.path).dimensions).to eq([ 1000, 700 ])

      patch study_log_path(log), params: params(content: "", remove_image: "1")
      expect(File).to exist(log.reload.image.path)
      expect(page.at_css("input[name='study_log[remove_image]']")["value"]).to eq("1") # 外したことは覚えておく

      patch study_log_path(log), params: params(remove_image: "1")
      expect(log.reload.image).to be_blank
    end

    it "バッジをもらった投稿のときだけ、その場で知らせる" do
      2.times { |i| create(:study_log, user: user, study_genre: study_genre, date: (i + 1).days.ago.to_date) }
      post study_logs_path, params: params
      expect(flash[:notice]).to eq("学習記録が作成されました！\n3日のスタンプを獲得しました！")
      post study_logs_path, params: params
      expect(flash[:notice]).to eq("学習記録が作成されました！")
    end

    it "使えない形式の画像は、欄のすぐ下で断る" do
      post study_logs_path, params: params(image: upload(name: "photo.heic", type: "image/heic"))
      expect(response).to have_http_status(:unprocessable_content)
      expect(page.css("main form p[role=alert]").map(&:text).join).to include("画像に\"heic\"のファイルは使えません")
    end
  end
end
