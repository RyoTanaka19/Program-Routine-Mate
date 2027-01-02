require 'rails_helper'

RSpec.describe "StudyGenres", type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let!(:study_genre) { create(:study_genre, user: user, name: "Ruby") }
  let!(:other_study_genre) { create(:study_genre, user: other_user, name: "SQL") }

  # 1日1件ずつ、指定した日数分の記録を作る
  def record(genre, days)
    days.times { |i| create(:study_log, user: user, study_genre: genre, date: i.days.ago.to_date) }
  end

  def change_to(name, genre = study_genre)
    patch study_genre_path(genre), params: { study_genre: { name: name } }
  end

  def card(label)
    Nokogiri::HTML(response.body).at_css("[data-genre='#{label}']")
  end

  describe "ジャンル一覧" do
    it "ログインしていなくても見られ、決めるときはログインへ案内する" do
      get study_genres_path
      expect(response).to have_http_status(:ok)
      expect(card("Ruby").text).to include("Webサービス作りによく使われる言語")
      expect(card("Ruby").at_css("a[href='#{new_user_session_path}']")).to be_present
    end

    it "選べるジャンルが、もれなく1回ずつ並ぶ" do
      get study_genres_path
      labels = Nokogiri::HTML(response.body).css("[data-genre]").map { |item| item["data-genre"] }
      expect(labels).to match_array(StudyGenre::GENRES.keys)
    end

    it "初学者におすすめのジャンルだけに印を付け、先に並べる" do
      get study_genres_path
      cards = Nokogiri::HTML(response.body).css("[data-genre]")
      marked = cards.select { |item| item.text.include?("初学者におすすめ") }.map { |item| item["data-genre"] }
      expect(marked).to eq([ "HTML", "CSS", "JavaScript", "Ruby", "PHP", "Python" ])
      expect(cards.first(6).map { |item| item["data-genre"] }).to eq(marked)
    end

    it "今週学習している人だけを数え、投稿を見に行ける" do
      create(:study_log, user: user, study_genre: study_genre)
      create(:study_log, user: user, study_genre: study_genre)
      create(:study_log, user: other_user, study_genre: other_study_genre, date: 8.days.ago.to_date)

      get study_genres_path
      expect(card("Ruby").text).to include("今週1人が学習中", "投稿を見る（2件）")
      expect(card("SQL").text).to include("投稿を見る（1件）")
      expect(card("SQL").text).not_to include("学習中")

      get card("SQL").at_css("a[href*='study_genre_name_eq']")["href"]
      expect(response).to have_http_status(:ok)
    end

    it "まだ決めていない人は、その場で決められる" do
      newcomer = create(:user)
      sign_in newcomer
      get study_genres_path
      form = card("PHP").at_css("form")
      post form["action"], params: { study_genre: { name: form.at_css("input[name='study_genre[name]']")["value"] } }
      expect(newcomer.current_genre.display_name).to eq("PHP")
    end

    it "学習中の人には、今のジャンルを示し、変える前に確認を出す" do
      sign_in user
      record(study_genre, 5)
      get study_genres_path
      expect(card("Ruby").text).to include("選択中")
      expect(card("Ruby").text).not_to include("変更")
      expect(card("SQL").at_css("form")["data-turbo-confirm"]).to include("Rubyは5日目です。SQLに変えると、1日目から始まります。")
    end
  end

  describe "選択の取り消し" do
    before { sign_in user }

    def cancel_form
      get study_genres_path
      card("Ruby").at_css("form[action='#{cancel_study_genre_path(study_genre)}']")
    end

    it "記録がなければ、確認してから選択を取り消す" do
      expect(cancel_form["data-turbo-confirm"]).to eq("「Ruby」の選択を取り消しますか？")
      patch cancel_study_genre_path(study_genre)
      expect(response).to redirect_to(study_genres_path)
      expect(user.current_genre).to be_nil
      expect(StudyGenre.exists?(study_genre.id)).to be(false)
    end

    it "記録とバッジは残し、もう一度選ぶと続きから始まる" do
      record(study_genre, 3)
      expect(cancel_form["data-turbo-confirm"]).to include("3日分の記録とスタンプは残ります。", "続きから始まります。")
      expect { patch cancel_study_genre_path(study_genre) }.not_to change { [ user.study_logs.count, user.user_study_badges.count ] }
      expect(user.current_genre).to be_nil

      [ study_genres_path, study_logs_path, study_badges_path, calendar_path, user_path(user), study_genre_path(study_genre) ].each do |path|
        get path
        expect(response).to have_http_status(:ok)
      end
      get new_study_log_path
      expect(response).to redirect_to(new_study_genre_path)

      get study_genres_path
      expect(card("Ruby").css("button").map { |button| button.text.strip }).to eq(%w[選択])
      expect { post study_genres_path, params: { study_genre: { name: "Ruby" } } }.not_to change(StudyGenre, :count)
      expect(user.current_genre).to eq(study_genre)
      expect(user.current_genre.continuous_days).to eq(3)
    end

    it "前に選んだジャンルがあれば、そこへ戻る" do
      study_genre.update_column(:created_at, 1.day.ago)
      record(study_genre, 2)
      change_to("Java")
      java = user.current_genre
      get study_genres_path
      expect(card("Java").at_css("form")["data-turbo-confirm"]).to eq("「Java」の選択を取り消しますか？\n前に選んだ「Ruby」に戻ります。")
      patch cancel_study_genre_path(java)
      expect(user.current_genre).to eq(study_genre)
    end

    it "21日達成したジャンル、選択中でないジャンル、ほかの人のジャンルは取り消せない" do
      patch cancel_study_genre_path(other_study_genre)
      expect(other_user.current_genre).to eq(other_study_genre)

      record(study_genre, 21)
      expect(cancel_form).to be_nil
      patch cancel_study_genre_path(study_genre)
      expect(user.current_genre).to eq(study_genre)

      create(:study_genre, user: user, name: "Java")
      patch cancel_study_genre_path(study_genre)
      expect(study_genre.reload.canceled_at).to be_nil
    end
  end

  describe "ジャンルの設定画面" do
    it "自分のジャンルが出る" do
      sign_in user
      get new_study_genre_path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include(study_genre_path(study_genre))
      expect(response.body).not_to include(study_genre_path(other_study_genre))
    end

    it "ログインしていなければ、ログイン画面へ移る" do
      get new_study_genre_path
      expect(response).to redirect_to(new_user_session_path)
      expect(flash[:alert]).to eq("ログインしてください。")
    end

    it "今のジャンルで21日記録すると、次のジャンルに決められる" do
      sign_in user
      record(study_genre, 20)
      get new_study_genre_path
      expect(Nokogiri::HTML(response.body).css("[data-genre] button").map { |button| button.text.strip }).not_to include("選択")

      create(:study_log, user: user, study_genre: study_genre, date: 20.days.ago.to_date)
      get new_study_genre_path
      expect(Nokogiri::HTML(response.body).css("[data-genre] button").map { |button| button.text.strip }).to include("選択")
    end
  end

  describe "ジャンルを足す" do
    before { sign_in user }

    it "21日記録していれば足せる" do
      record(study_genre, 21)

      expect { post study_genres_path, params: { study_genre: { name: "JavaScript" } } }.to change(user.study_genres, :count).by(1)
      expect(response).to redirect_to(new_study_log_path(study_genre_id: StudyGenre.last.id))
      expect(flash[:notice]).to eq("ジャンルが設定されました。")
    end

    it "21日に足りなければ足せない" do
      post study_genres_path, params: { study_genre: { name: "JavaScript" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("新しいジャンルを設定する条件が満たされていません。")
    end

    it "すでにあるジャンルは足せない" do
      record(study_genre, 21)
      post study_genres_path, params: { study_genre: { name: "Ruby" } }
      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("すでに設定しているジャンルは設定できません。")
    end
  end

  describe "ジャンルを変える" do
    before { sign_in user }

    it "記録がなければ、名前だけが変わる" do
      expect { change_to("Git") }.not_to change(StudyGenre, :count)
      expect(response).to redirect_to(new_study_log_path(study_genre_id: study_genre.id))
      expect(study_genre.reload.name).to eq("Git")
    end

    it "記録があれば、記録は元のジャンルに残し、新しいジャンルで1日目から始める" do
      study_log = create(:study_log, user: user, study_genre: study_genre)

      expect { change_to("Git") }.to change(user.study_genres, :count).by(1)

      new_genre = user.study_genres.find_by!(name: "Git")
      expect(response).to redirect_to(new_study_log_path(study_genre_id: new_genre.id))
      expect(study_log.reload.study_genre).to eq(study_genre)
      expect(study_genre.reload.name).to eq("Ruby")
      expect(new_genre.study_logs).to be_empty
    end

    it "変えたあとも、前の記録を編集できる" do
      study_log = create(:study_log, user: user, study_genre: study_genre)
      change_to("Git")

      patch study_log_path(study_log), params: { study_log: { content: "書き直した" } }
      expect(response).to redirect_to(study_log_path(study_log))
      expect(study_log.reload).to have_attributes(content: "書き直した", study_genre: study_genre)
    end

    it "変える前のジャンルは設定画面に出ず、投稿画面では選べる" do
      create(:study_log, user: user, study_genre: study_genre)
      change_to("Git")

      get new_study_genre_path
      expect(response.body).not_to include(study_genre_path(study_genre))

      get new_study_log_path
      options = Nokogiri::HTML(response.body).css("#study_log_study_genre_id option").map(&:text)
      expect(options).to contain_exactly("Ruby", "Git")
    end

    it "前に使っていたジャンルを選ぶと、続け方を知らせる" do
      create(:study_log, user: user, study_genre: study_genre)
      change_to("Git")
      change_to("Ruby", user.study_genres.find_by!(name: "Git"))

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.body).to include("前に設定したジャンルです。")
    end

    it "同じジャンルや、選べない名前には変えられない" do
      { "Ruby" => "現在のジャンルでの更新はできません。", "存在しないジャンル" => "ジャンルの更新に失敗しました。" }.each do |name, message|
        change_to(name)
        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include(message)
      end
      expect(study_genre.reload.name).to eq("Ruby")
    end

    it "他人のジャンルの編集画面は開けない" do
      get edit_study_genre_path(other_study_genre)
      expect(response).to have_http_status(:not_found)
    end

    it "他人のジャンルは変えられない" do
      change_to("Git", other_study_genre)
      expect(response).to have_http_status(:not_found)
      expect(other_study_genre.reload.name).to eq("SQL")
    end
  end

  describe "ジャンルの詳細" do
    it "他人のジャンルも見られる" do
      get study_genre_path(other_study_genre)
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("データを取り出したり、保存したりする言語")
    end

    it "日数と、そのジャンルの記録だけを新しい順に出す" do
      sign_in user
      record(study_genre, 11)
      other = build(:study_genre, user: user, name: "PHP").tap { |genre| genre.save!(validate: false) }
      create(:study_log, user: user, study_genre: other, content: "PHPの記録")

      get study_genre_path(study_genre)
      page = Nokogiri::HTML(response.body)
      expect(page.at_css("#genre_progress").text).to include("11日目", "あと10日")
      links = page.css("main ul a[href^='/study_logs/']").map { |link| link["href"] }
      expect(links).to eq(study_genre.study_logs.newest.limit(10).map { |log| study_log_path(log) })
      expect(page.at_css("main").text).not_to include("PHPの記録")
    end

    it "21日達成したら言葉で祝い、今のジャンルなら次を案内する" do
      record(study_genre, 21)
      get study_genre_path(study_genre)
      expect(response.body).to include("21日達成！")
      expect(response.body).not_to include("おめでとうございます")

      sign_in user
      get study_genre_path(study_genre)
      progress = Nokogiri::HTML(response.body).at_css("#genre_progress")
      expect(progress.text).to include("21日達成、おめでとうございます！")
      expect(progress.at_css("a[href='#{new_study_genre_path}']")).to be_present
    end

    it "まだ記録がなければ、本人にだけ書くボタンを出す" do
      get study_genre_path(study_genre)
      expect(response.body).to include("まだ記録がありません。")
      expect(response.body).not_to include("本日の記録を書く")
      sign_in user
      get study_genre_path(study_genre)
      expect(Nokogiri::HTML(response.body).at_css("#genre_progress a[href='#{new_study_log_path}']")).to be_present
    end

    it "ないジャンルなら、一覧へ移る" do
      get study_genre_path(0)
      expect(response).to redirect_to(study_genres_path)
      expect(flash[:alert]).to eq("指定されたジャンルは見つかりません。")
    end
  end

  StudyGenre::RETIRED_GENRES.each do |label, name|
    it "選べなくしたジャンル（#{label}）は新しく決められないが、前の記録は見られる" do
      owner = create(:user)
      sign_in owner
      expect { post study_genres_path, params: { study_genre: { name: name } } }.not_to change(StudyGenre, :count)

      old = build(:study_genre, user: owner, name: name).tap { |genre| genre.save!(validate: false) }
      create(:study_log, user: owner, study_genre: old)
      expect(old.display_name).to eq(label)
      [ study_genre_path(old), study_genres_path, study_badges_path, study_logs_path, user_path(owner) ].each do |path|
        get path
        expect(response).to have_http_status(:ok)
        expect(response.body).to include(label)
      end
    end
  end
end
