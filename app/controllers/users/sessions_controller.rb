class Users::SessionsController < Devise::SessionsController
  # ログインに失敗すると、Deviseが理由を入れてこの画面を出し直す。
  # 理由は入力欄の上に出し、通知には結果だけを出す
  def new
    if request.post? && flash[:alert].present?
      @login_error = flash[:alert]
      flash.now[:alert] = t("sessions.login_failed")
    end
    super
  end
end
