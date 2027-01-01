require 'rails_helper'

RSpec.describe "管理用の画面（/sidekiq）", type: :request do
  def open_with(user, password)
    credentials = ActionController::HttpAuthentication::Basic.encode_credentials(user, password)
    get "/sidekiq", headers: { "HTTP_AUTHORIZATION" => credentials }
  end

  around do |example|
    before = ENV.to_h.slice("SIDEKIQ_USER", "SIDEKIQ_PASSWORD")
    example.run
  ensure
    %w[SIDEKIQ_USER SIDEKIQ_PASSWORD].each { |key| ENV[key] = before[key] }
  end

  it "ユーザー名とパスワードがなければ開けない" do
    get "/sidekiq"
    expect(response).to have_http_status(:unauthorized)
  end

  it "ログインしている利用者でも開けない" do
    sign_in create(:user)
    get "/sidekiq"
    expect(response).to have_http_status(:unauthorized)
  end

  it "環境変数を設定していないときは、空の入力でも開けない" do
    ENV["SIDEKIQ_USER"] = ENV["SIDEKIQ_PASSWORD"] = nil
    open_with("", "")
    expect(response).to have_http_status(:unauthorized)
  end

  it "正しい組み合わせのときだけ開ける" do
    ENV["SIDEKIQ_USER"] = "admin"
    ENV["SIDEKIQ_PASSWORD"] = "secret-for-test"

    [ %w[admin wrong], %w[wrong secret-for-test] ].each do |user, password|
      open_with(user, password)
      expect(response).to have_http_status(:unauthorized)
    end

    # 正しいときは、鍵の先（Redisを使う画面）に進む
    allow_any_instance_of(Sidekiq::Web::Application).to receive(:call).and_return([ 200, {}, [ "ok" ] ])
    open_with("admin", "secret-for-test")
    expect(response).to have_http_status(:ok)
  end
end
