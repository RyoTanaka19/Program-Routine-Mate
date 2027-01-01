# ログインしていない人をログイン画面へ案内するときに、開こうとしていた画面を覚えておく
class LoginFailureApp < Devise::FailureApp
  private

  # 画面として開いたものだけを覚える（通知の取得や、リンクに触れただけの先読みは覚えない）
  def store_location!
    super if request.format == :html && request.headers["X-Sec-Purpose"] != "prefetch"
  end
end
