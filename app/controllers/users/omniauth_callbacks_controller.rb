# frozen_string_literal: true

# SNS認証後のコールバック処理を行うコントローラー
class Users::OmniauthCallbacksController < Devise::OmniauthCallbacksController
  # 古い画面から押したときの失敗も、ここで受け取って知らせる（ログイン画面へ戻すだけで、何も変えない）
  skip_before_action :verify_authenticity_token, only: :failure

  # Googleログイン時の処理
  def google_oauth2
    callback_for(:google)
  end

  # Googleの画面でやめたときや、うまくつながらなかったとき（privateにすると、エラーの画面になる）
  def failure
    redirect_to new_user_session_path, alert: I18n.t("omniauth.callbacks.failure")
  end

  private

  def callback_for(provider)
    @user = User.from_omniauth(request.env["omniauth.auth"])

    if @user.new_record?
      @user.skip_password_validation = true
      unless @user.save
        return failure
      end
    end

    sign_in_and_redirect @user, event: :authentication
    set_flash_message(:notice, :success, kind: I18n.t("omniauth.providers.#{provider}")) if is_navigational_format?
  end
end
