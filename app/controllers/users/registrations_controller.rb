class Users::RegistrationsController < Devise::RegistrationsController
  before_action :authenticate_user!, only: [ :edit, :update ]

  # 登録できなかったときは、通知でも知らせる（理由は入力欄の上に出す）
  def create
    super do |user|
      flash.now[:alert] = t("users.sign_up_failed") unless user.persisted?
    end
  end

  protected

  # チェックの情報が送られてこなければ、同意していないとみなす
  def sign_up_params
    super.with_defaults(terms_agreed: "0")
  end

  # サインアップ後のリダイレクト先
  def after_sign_up_path_for(resource)
    study_logs_path
  end

  # ユーザー情報更新時にパスワードなしで更新
  def update_resource(resource, params)
    # パスワードなしでプロフィール更新
    resource.update_without_password(params)
  end

  # 更新後のリダイレクト先
  def after_update_path_for(resource)
    user_path(current_user.id)
  end
end
