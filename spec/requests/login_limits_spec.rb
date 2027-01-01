require 'rails_helper'

RSpec.describe "ログイン・登録の回数の制限", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let!(:user) { create(:user, email: "taro@example.com") }
  let(:page) { Nokogiri::HTML(response.body) }

  before do
    store = ActiveSupport::Cache::MemoryStore.new
    allow(Rails).to receive(:cache).and_return(store)
  end

  def log_in(password, email: "taro@example.com", ip: "203.0.113.1", path: user_session_path)
    post path, params: { user: { email: email, password: password } }, headers: { "CF-Connecting-IP" => ip }
  end

  def logged_in?
    get user_path(user)
    response.successful?
  end

  it "5回続けて間違えると、正しいパスワードでも1分間は入れない" do
    5.times { log_in("wrong-password") }
    expect(response).to have_http_status(:unprocessable_content)

    log_in("password123")
    expect(response).to have_http_status(:too_many_requests)
    expect(page.at_css("main [role=alert]").text).to include("一時的にログインできません", "秒ほど待ってから")
    expect(page.at_css("#user_email")["value"]).to eq("taro@example.com")
    expect(logged_in?).to be false

    travel 61.seconds do
      log_in("password123")
      expect(response).to redirect_to(user_path(user)) # 上で開こうとした画面に戻る
    end
  end

  it "4回の間違いなら入れて、回数は0に戻る" do
    2.times do
      4.times { log_in("wrong-password") }
      log_in("password123")
      expect(response).to redirect_to(study_logs_path)
      delete destroy_user_session_path
    end
  end

  it "ほかの人のログインは止めない" do
    create(:user, email: "hanako@example.com")
    5.times { log_in("wrong-password") }
    log_in("password123", email: "hanako@example.com")
    expect(response).to redirect_to(study_logs_path)
  end

  it "接続元や大文字・小文字を変えても、1時間に20回で止まる" do
    20.times { |i| log_in("wrong-password", email: [ "taro@example.com", " TARO@example.com" ][i % 2], ip: "203.0.113.#{i}") }
    log_in("password123", ip: "198.51.100.1")
    expect(response).to have_http_status(:too_many_requests)
    expect(page.at_css("main [role=alert]").text).to include("60分ほど待ってから")
  end

  it "画面を通さない形で送られても、回数に数える" do
    5.times { log_in("wrong-password", path: "#{user_session_path}.json") }
    log_in("password123")
    expect(response).to have_http_status(:too_many_requests)
  end

  it "おかしな形で送られても、エラーにならない" do
    post user_session_path, params: { user: "x" }
    expect(response.status).to be < 500
  end

  it "登録は、同じ接続元から1分に10回まで" do
    sign_up = lambda do |i|
      post user_registration_path, params: {
        user: { name: "利用者", email: "new#{i}@example.com", password: "password123", password_confirmation: "password123", terms_agreed: "1" }
      }
    end
    10.times { |i| sign_up.call(i); delete destroy_user_session_path }

    expect { sign_up.call(10) }.not_to change(User, :count)
    expect(response).to have_http_status(:too_many_requests)
    expect(page.at_css("form#new_user [role=alert]").text).to include("1分ほど待ってから")
    expect(page.at_css("#user_name")["value"]).to eq("利用者")

    travel(61.seconds) { expect { sign_up.call(10) }.to change(User, :count).by(1) }
  end

  it "Googleの画面でやめると、ログイン画面に戻って赤い通知で知らせる" do
    get "/users/auth/google_oauth2/callback", params: { error: "access_denied" }
    expect(response).to redirect_to(new_user_session_path)
    follow_redirect!
    expect(page.at_css("#flash-message-0")["class"]).to include("bg-red-500")
    expect(page.at_css("#flash-message-0 span").text).to eq("Googleでログインできませんでした。")
  end
end
