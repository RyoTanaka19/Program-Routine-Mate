# frozen_string_literal: true

# パスワード再設定に関するコントローラー（Deviseを継承）
class Users::PasswordsController < Devise::PasswordsController
  MAX_REQUESTS_PER_MINUTE = 6 # 同じ接続元から、1分にメールを頼める回数

  # Googleで登録した人が、ログインしたままパスワードを決められるようにする
  skip_before_action :require_no_authentication

  # 再設定のメールを頼む
  def create
    email = requested_email
    return stop_request(:email_blank, :unprocessable_content) if email.blank?

    limiter = AttemptLimiter.new("password_request:#{client_ip}", max: MAX_REQUESTS_PER_MINUTE, period: 1.minute)
    return stop_request(:too_many, :too_many_requests) if limiter.seconds_left

    limiter.hit
    sent = PasswordResetMail.new(email).deliver
    if user_signed_in?
      redirect_to user_path(current_user), sent ? { notice: t("password_reset.sent") } : { alert: t("password_reset.not_sent") }
    else
      # 登録の有無も、送れたかどうかも見分けられないように、いつも同じ案内をする
      redirect_to new_user_session_path, notice: t("password_reset.requested")
    end
  end

  # メールのリンクから開く画面
  def edit
    user = resource_class.with_reset_password_token(params[:reset_password_token].to_s)
    return ask_again unless user&.reset_password_period_valid?

    super
  end

  # 新しいパスワードを保存する
  def update
    self.resource = resource_class.reset_password_by_token(resource_params)

    if resource.errors.empty?
      flash[:notice] = t("password_reset.updated") if is_navigational_format?
      sign_in(resource_name, resource, force: true) # ログイン中でも、新しいパスワードでログインし直す
      respond_with resource, location: after_sign_in_path_for(resource)
    elsif resource.errors.include?(:reset_password_token)
      ask_again # 入力している間に、期限が切れた
    else
      respond_with resource
    end
  end

  private

  def requested_email
    user = params[:user]
    user.respond_to?(:permit) ? user[:email].to_s.strip : ""
  end

  # 入力した内容を残したまま知らせる
  def stop_request(reason, status)
    return redirect_to(user_path(current_user), alert: t("password_reset.#{reason}")) if user_signed_in?

    self.resource = resource_class.new(email: requested_email)
    resource.errors.add(:base, t("password_reset.#{reason}"))
    render :new, status: status
  end

  # リンクが使えないときは、メールを頼み直す画面を出す
  def ask_again
    self.resource = resource_class.new
    resource.errors.add(:base, t("password_reset.link_expired"))
    render :new, status: :gone
  end
end
