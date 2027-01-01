require 'rails_helper'

RSpec.describe "ログインまわりの画面", type: :request do
  let(:page) { Nokogiri::HTML(response.body) }

  it "ログイン画面から、新規登録と再設定の画面へ移れる" do
    get new_user_session_path
    expect(page.css("main a[href='#{new_user_registration_path}']").text).to eq("新規登録")
    expect(page.css("main a[href='#{new_user_password_path}']")).to be_present
    expect(response.body).not_to include("6文字以上")
    expect(page.css("main input[type=checkbox]")).to be_empty
  end

  it "ヘッダーの新規登録は、ログインしていないときだけ出る" do
    get study_logs_path
    expect(response.body).to include(new_user_registration_path)

    sign_in create(:user)
    get study_logs_path
    expect(response.body).not_to include(new_user_registration_path)
  end

  it "ヘッダーの文字は、開いている画面に合わせて変わる" do
    label = -> { Nokogiri::HTML(response.body).css("button[aria-controls='login-menu']").text.strip }

    { new_user_registration_path => "新規登録", new_user_session_path => "ログイン", study_logs_path => "ログイン" }.each do |path, text|
      get path
      expect(label.call).to eq(text)
    end

    post user_registration_path, params: { user: { name: "" } } # 入力の間違いで戻ってきたとき
    expect(label.call).to eq("新規登録")
  end

  it "Googleのボタンは、ログイン画面だけにある" do
    buttons = -> { Nokogiri::HTML(response.body).css("form[action^='/users/auth/']").map { |f| [ f["action"], f["method"] ] } }

    get new_user_session_path
    expect(buttons.call).to eq([ [ user_google_oauth2_omniauth_authorize_path, "post" ] ])
    get new_user_registration_path
    expect(buttons.call).to be_empty
  end

  it "タブの名前は画面ごとに違い、日本語のページだと伝える" do
    {
      new_user_registration_path => "新規登録", new_user_session_path => "ログイン",
      new_user_password_path => "パスワードの再設定", terms_path => "利用規約", privacy_path => "プライバシーポリシー",
      contact_path => "お問い合わせ"
    }.each do |path, name|
      get path
      html = Nokogiri::HTML(response.body)
      expect(html.title).to eq("#{name} | ProgramRoutineMate")
      expect(html.at_css("html")["lang"]).to eq("ja")
    end
  end

  it "（必須）と書いた欄には、必須の設定もある" do
    [ new_user_registration_path, new_user_session_path, new_user_password_path, contact_path, edit_user_password_path(reset_password_token: create(:user).send(:set_reset_password_token)) ].each do |path|
      get path
      fields = Nokogiri::HTML(response.body).css("main [data-required-fields-target=field]")
      expect(fields).to be_present
      expect(fields).to all(satisfy { |field| field.key?("required") })
    end
  end

  describe "ログインしたあとの行き先" do
    let!(:user) { create(:user, email: "taro@example.com") }

    def log_in
      post user_session_path, params: { user: { email: "taro@example.com", password: "password123" } }
    end

    it "開こうとしていた画面に戻る" do
      [ calendar_path(month: "2026-12"), new_study_genre_path ].each do |path|
        get path
        expect(response).to redirect_to(new_user_session_path)
        log_in
        expect(response).to redirect_to(path)
        delete destroy_user_session_path
      end
    end

    it "パスワードを間違えたあとでも戻れて、2回目からは投稿一覧に移る" do
      get calendar_path
      post user_session_path, params: { user: { email: "taro@example.com", password: "wrong-password" } }
      log_in
      expect(response).to redirect_to(calendar_path)
      delete destroy_user_session_path
      log_in
      expect(response).to redirect_to(study_logs_path)
    end

    it "通知の取得・先読み・送信だけでは、行き先にしない" do
      get latest_notifications_path, headers: { "Accept" => "text/vnd.turbo-stream.html" }
      get calendar_path, headers: { "X-Sec-Purpose" => "prefetch" }
      patch read_all_notifications_path
      log_in
      expect(response).to redirect_to(study_logs_path)
    end
  end

  it "短いパスワードには変えられない" do
    user = create(:user)
    token = user.send(:set_reset_password_token)
    put user_password_path, params: { user: { reset_password_token: token, password: "short", password_confirmation: "short" } }
    expect(user.reload.valid_password?("password123")).to be true
  end

  it "メールのリンクから、新しいパスワードを決められる" do
    user = create(:user)
    token = user.send(:set_reset_password_token) # メールは送らず、リンクの鍵だけを作る

    get edit_user_password_path(reset_password_token: token)
    expect(page.css("input[type=password]").size).to eq(2)

    put user_password_path, params: {
      user: { reset_password_token: token, password: "new-password", password_confirmation: "new-password" }
    }
    expect(user.reload.valid_password?("new-password")).to be true
  end
end
