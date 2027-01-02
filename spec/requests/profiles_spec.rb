require 'rails_helper'

RSpec.describe "マイページでの編集", type: :request do
  let(:user) { create(:user, name: "花子", email: "hanako@example.com", provider: nil, uid: nil) }

  before { sign_in user }

  def page
    Nokogiri::HTML(response.body)
  end

  def save(field, **values)
    put user_registration_path, params: { field: field, user: values }
  end

  it "鉛筆を押した項目だけが、入力欄になる" do
    get user_path(user)
    expect(page.css("main form input[name='field']")).to be_empty
    expect(page.css("a[href*='edit=']").size).to eq(5)

    get user_path(user, edit: "name")
    expect(page.at_css("turbo-frame#profile_name input[name='user[name]']")["value"]).to eq("花子")
    expect(page.css("input[name='field']").size).to eq(1)
  end

  it "ほかの人のページでは編集できず、メールアドレスも見えない" do
    other = create(:user, email: "other@example.com")
    get user_path(other, edit: "name")
    expect(page.css("a[href*='edit='], input[name='field']")).to be_empty
    expect(response.body).not_to include("other@example.com")
    expect(response.body).not_to include("未ログイン")
  end

  it "ユーザー名と自己紹介は、パスワードなしで変えられる" do
    save("name", name: "はなこ")
    expect(response).to redirect_to(user_path(user))
    save("self_introduction", self_introduction: "よろしくお願いします")
    expect(user.reload).to have_attributes(name: "はなこ", self_introduction: "よろしくお願いします")
  end

  it "保存できないときは、理由を出して入力欄を開いたままにする" do
    save("name", name: "")
    expect(response).to have_http_status(:unprocessable_content)
    expect(page.at_css("#profile_name [role=alert]").text).to include("ユーザー名を入力してください")
    expect(user.reload.name).to eq("花子")
  end

  it "メールアドレスは、現在のパスワードが正しいときだけ変えられる" do
    [ nil, "", "wrong-password" ].each do |password|
      save("email", email: "new@example.com", current_password: password)
      expect(response).to have_http_status(:unprocessable_content)
      expect(user.reload.email).to eq("hanako@example.com")
    end
    expect(page.at_css("#profile_email [role=alert]").text.strip).to eq("現在のパスワードが違います")
    save("email", email: "new@example.com", current_password: "password123")
    expect(user.reload.email).to eq("new@example.com")
  end

  it "ほかの項目にまぜて、メールアドレスやパスワードを変えることはできない" do
    save("name", name: "はなこ", email: "new@example.com", password: "newpassword1", password_confirmation: "newpassword1")
    expect(user.reload.email).to eq("hanako@example.com")
    expect(user.valid_password?("password123")).to be(true)

    save("unknown", email: "new@example.com")
    expect(user.reload.email).to eq("hanako@example.com")
  end

  it "パスワードは、現在のパスワードが正しいときだけ変えられ、ログインしたままになる" do
    save("password", password: "newpassword1", password_confirmation: "newpassword1", current_password: "wrong-password")
    save("password", password: "newpassword1", password_confirmation: "different1", current_password: "password123")
    save("password", password: "newpassword1", current_password: "password123")
    save("password", password: "", password_confirmation: "", current_password: "password123")
    expect(response).to have_http_status(:unprocessable_content)
    expect(user.reload.valid_password?("password123")).to be(true)

    save("password", password: "newpassword1", password_confirmation: "newpassword1", current_password: "password123")
    expect(user.reload.valid_password?("newpassword1")).to be(true)
    get user_path(user)
    expect(response).to have_http_status(:ok)
  end

  def upload(name, type, content = Rails.root.join("public/icon.png").binread)
    Rack::Test::UploadedFile.new(StringIO.new(content), type, original_filename: name)
  end

  it "画像を変えて、外せる" do
    save("profile_image", profile_image: upload("me.png", "image/png"), remove_profile_image: "0")
    expect(user.reload.profile_image?).to be(true)

    save("profile_image", remove_profile_image: "1")
    expect(user.reload.profile_image?).to be(false)
  end

  it "画像ではないファイルや、2MBを超える画像は、日本語で断る" do
    allow_any_instance_of(ProfileImageUploader).to receive(:enable_processing).and_return(true) # 中身が画像かどうかは、加工のときに分かる
    png = Rails.root.join("public/icon.png").binread
    {
      upload("memo.txt", "text/plain", "text") => "のファイルは使えません。別の画像を選んでください",
      upload("fake.png", "image/png", "<script>alert(1)</script>") => "プロフィール画像を読み込めませんでした",
      upload("big.png", "image/png", png + "0" * 2.megabytes) => "プロフィール画像は2MBまでの画像を選んでください"
    }.each do |file, message|
      save("profile_image", profile_image: file)
      expect(page.at_css("#profile_profile_image ul[role=alert]").text).to include(message)
      expect(user.reload.profile_image?).to be(false)
    end
  end

  it "Googleで登録した人は、ログインしたままメールでパスワードを決められる" do
    allow(Devise).to receive(:mailer_sender).and_return("from@example.com")
    user.update!(provider: "google_oauth2", uid: "1")
    get user_path(user, edit: "email")
    expect(response.body).not_to include("パスワード設定", "Googleで登録した方へ")
    get user_path(user, edit: "password")
    expect(response.body).to include("パスワード設定", "Googleで登録した方へ")

    post user_password_path, params: { user: { email: user.email } }
    expect(response).to redirect_to(user_path(user))
    token = Nokogiri::HTML(ActionMailer::Base.deliveries.last.body.decoded).at_css("a[href*='reset_password_token']")["href"][/token=([\w-]+)/, 1]
    get edit_user_password_path(reset_password_token: token)
    expect(response).to have_http_status(:ok)
    put user_password_path, params: { user: { reset_password_token: token, password: "newpassword1", password_confirmation: "newpassword1" } }
    expect(user.reload.valid_password?("newpassword1")).to be(true)
    get user_path(user)
    expect(response).to have_http_status(:ok)
  end

  it "前の編集画面を開くと、マイページに案内する" do
    get edit_user_registration_path
    expect(response).to redirect_to(user_path(user))
  end

  it "投稿がないときは、次の一歩を見せる" do
    get user_path(user)
    expect(page.at_css("main a[href='#{new_study_genre_path}']").text).to include("ジャンルを決める")

    create(:study_genre, user: user)
    get user_path(user)
    expect(page.at_css("main a[href='#{new_study_log_path}']").text).to include("本日の記録を書く")
  end

  it "投稿は、学習した日の新しい順に10件ずつ、日付とジャンルを添えて出す" do
    genre = create(:study_genre, user: user)
    12.times { |i| create(:study_log, user: user, study_genre: genre, content: "記録#{i + 1}", date: Date.new(2027, 1, 12) - i) }
    posts = -> { page.css("#profile_posts li").map { |li| li.css("span").map { |span| span.text.strip } } }

    get user_path(user)
    expect(posts.call.size).to eq(10)
    expect(posts.call.first).to eq([ "2027年01月12日(火)・#{genre.display_name}", "記録1" ])
    expect(page.css("#profile_posts nav").text).to include("次へ")
    get user_path(user, page: 2)
    expect(posts.call.map(&:last)).to eq([ "記録11", "記録12" ])

    # 保存できなかった画面のリンクに、入力したパスワードが入らない
    save("password", password: "secret-input1", password_confirmation: "different1", current_password: "password123")
    links = page.css("#profile_posts nav a").map { |a| a["href"] }
    expect(links).to all(start_with(user_path(user)))
    expect(links.join).not_to match(/secret|password|field/)
  end

  it "「保存して次の編集」を選ぶと、保存したあとに次の項目を開く" do
    put user_registration_path, params: { field: "name", next: "email", user: { name: "はなこ" } }
    expect(response).to redirect_to(user_path(user, edit: "email"))
    expect(user.reload.name).to eq("はなこ")

    put user_registration_path, params: { field: "name", next: "admin", user: { name: "はなこ" } }
    expect(response).to redirect_to(user_path(user))
  end

  it "タブの名前は、自分とほかの人で変わる" do
    get user_path(user)
    expect(page.title).to eq("マイページ | ProgramRoutineMate")
    other = create(:user, name: "太郎")
    get user_path(other)
    expect(page.title).to eq("太郎さんのプロフィール | ProgramRoutineMate")
  end

  it "画像のない人は人の形の絵で、メニューはキーボードでも開けるボタンになっている" do
    get user_path(user)
    expect(page.at_css("#profile_profile_image img")["src"]).to include("default_user_icon")
    button = page.at_css("button[aria-controls='user-menu']")
    expect(button.text.strip).to eq("メニュー")
    expect(page.css("#user-menu a").map(&:text)).to eq([ "マイページ", "スタンプとバッジ", "AI問題の回答履歴", "ログアウト" ])
  end
end
