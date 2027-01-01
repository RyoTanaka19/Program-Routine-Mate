class Users::SessionsController < Devise::SessionsController
  # Deviseがパスワードを調べるより先に止める（あとだと、止めている間も正しいパスワードで入れてしまう）
  prepend_before_action :stop_too_many_failures, only: :create

  # ログインに失敗すると、Deviseが理由を入れてこの画面を出し直す。
  # 理由は入力欄の上に出し、通知には結果だけを出す
  def new
    if request.post? && flash[:alert].present?
      @login_error = flash[:alert]
      flash.now[:alert] = t("sessions.login_failed")
    end
    super
  end

  # 失敗すると、Deviseは途中で処理を打ち切る。そのため、最後に必ず通る場所で数える
  def create
    logged_in = false
    super { logged_in = true }
  ensure
    logged_in ? login_limiter.clear : login_limiter.failed
  end

  private

  def stop_too_many_failures
    @locked_seconds = login_limiter.seconds_left
    return unless @locked_seconds

    self.resource = User.new(email: login_email)
    flash.now[:alert] = t("sessions.login_failed")
    render :new, status: :too_many_requests
  end

  def login_limiter
    @login_limiter ||= LoginLimiter.new(login_email, client_ip)
  end

  def login_email
    user = params[:user]
    user.respond_to?(:permit) ? user[:email].to_s : ""
  end
end
