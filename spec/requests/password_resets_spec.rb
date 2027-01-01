require 'rails_helper'

RSpec.describe "パスワードの再設定", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let!(:user) { create(:user, email: "taro@example.com") }
  let(:page) { Nokogiri::HTML(response.body) }
  let(:mails) { ActionMailer::Base.deliveries }
  let(:token) { user.send(:set_reset_password_token) }

  before do
    store = ActiveSupport::Cache::MemoryStore.new
    allow(Rails).to receive(:cache).and_return(store)
    allow(Devise).to receive(:mailer_sender).and_return("from@example.com")
    mails.clear
  end

  def ask(email, ip: "203.0.113.1")
    post user_password_path, params: { user: { email: email } }, headers: { "CF-Connecting-IP" => ip }
  end

  def answer
    [ response.status, response.location, flash.to_h ]
  end

  it "登録の有無・送りすぎ・送信の失敗のどれでも、同じ案内をする" do
    ask(" TARO@example.com ")
    sent = answer
    expect(sent).to eq([ 302, new_user_session_url, { "notice" => I18n.t("password_reset.requested") } ])
    expect(mails.size).to eq(1)

    ask("nobody@example.com")
    expect(answer).to eq(sent)
    ask("taro@example.com") # 1分以内の2通目
    expect(answer).to eq(sent)
    expect(mails.size).to eq(1)

    travel 61.seconds do
      allow_any_instance_of(User).to receive(:send_reset_password_instructions).and_raise(Errno::ECONNREFUSED)
      ask("taro@example.com")
      expect(answer).to eq(sent)
    end
  end

  it "同じ宛先には、接続元を変えても1日に10通まで" do
    12.times do |i|
      travel((i * 61).seconds) { ask("taro@example.com", ip: "203.0.113.#{i}") }
    end
    expect(mails.size).to eq(10)
  end

  it "同じ接続元から頼めるのは、1分に6回まで" do
    6.times { |i| ask("nobody#{i}@example.com") }
    ask("taro@example.com")
    expect(response).to have_http_status(:too_many_requests)
    expect(page.at_css("main [role=alert]").text).to include("1分ほど待ってから")
    expect(page.at_css("#user_email")["value"]).to eq("taro@example.com")
    expect(mails).to be_empty
  end

  it "空のままやおかしな形で送られても、エラーにならない" do
    [ { user: { email: " " } }, { user: "x" }, {} ].each do |params|
      post user_password_path, params: params
      expect(response).to have_http_status(:unprocessable_content)
      expect(page.at_css("main [role=alert]").text).to include("メールアドレスを入力してください")
    end
  end

  it "ログインしている人には、送れなかったことを知らせる" do
    sign_in user
    allow_any_instance_of(User).to receive(:send_reset_password_instructions).and_raise(Errno::ECONNREFUSED)
    ask(user.email)
    expect(response).to redirect_to(user_path(user))
    expect(flash[:alert]).to eq("メールを送れませんでした。時間をおいて、もう一度お試しください。")
  end

  it "使えないリンクを開くと、メールを頼み直す画面を出す" do
    user.update_columns(reset_password_sent_at: 7.hours.ago) if token
    [ token, "x" ].each do |bad|
      get edit_user_password_path(reset_password_token: bad)
      expect(response).to have_http_status(:gone)
      expect(page.at_css("main [role=alert]").text).to include("リンクの期限が切れているか、すでに使われています")
      expect(page.at_css("main #user_email")).to be_present
      expect(page.at_css("main input[type=password]")).to be_nil
    end
  end

  it "入力している間に期限が切れたときも、頼み直す画面を出す" do
    put user_password_path, params: { user: { reset_password_token: "x", password: "newpassword1", password_confirmation: "newpassword1" } }
    expect(response).to have_http_status(:gone)
    expect(response.body).not_to include("トークン")
  end

  it "一度使ったリンクは、もう使えない" do
    put user_password_path, params: { user: { reset_password_token: token, password: "newpassword1", password_confirmation: "newpassword1" } }
    expect(flash[:notice]).to eq("パスワードを再設定しました。")
    delete destroy_user_session_path
    get edit_user_password_path(reset_password_token: token)
    expect(response).to have_http_status(:gone)
  end

  it "再設定の鍵が入った画面では、アクセス解析を使わない" do
    get edit_user_password_path(reset_password_token: token)
    expect(response).to have_http_status(:ok)
    expect(response.body).not_to include("googletagmanager")
    get new_user_session_path
    expect(response.body).to include("googletagmanager")
  end
end
