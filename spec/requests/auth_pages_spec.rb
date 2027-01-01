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

  it "ログインと新規登録のどちらにも、Googleのボタンだけがある" do
    [ new_user_session_path, new_user_registration_path ].each do |path|
      get path
      expect(Nokogiri::HTML(response.body).css("form[action^='/users/auth/']").map { |f| [ f["action"], f["method"] ] })
        .to eq([ [ user_google_oauth2_omniauth_authorize_path, "post" ] ])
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
