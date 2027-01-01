require "sidekiq/web"

Sidekiq.configure_server do |config|
  config.redis = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }
end

Sidekiq.configure_client do |config|
  config.redis = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }
end

# 管理用の画面（/sidekiq）は、運営者だけが開けるようにする
# 環境変数を設定していないときは、誰も開けない
Sidekiq::Web.use(Rack::Auth::Basic, "Sidekiq") do |user, password|
  expected_user = ENV["SIDEKIQ_USER"].to_s
  expected_password = ENV["SIDEKIQ_PASSWORD"].to_s

  expected_user.present? && expected_password.present? &&
    ActiveSupport::SecurityUtils.secure_compare(user, expected_user) &
      ActiveSupport::SecurityUtils.secure_compare(password, expected_password)
end
