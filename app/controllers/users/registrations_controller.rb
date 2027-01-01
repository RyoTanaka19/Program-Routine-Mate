class Users::RegistrationsController < Devise::RegistrationsController
  # マイページで編集できる項目と、受け取る値
  EDITABLE_FIELDS = {
    "profile_image" => %i[ profile_image remove_profile_image ],
    "name" => %i[ name ],
    "self_introduction" => %i[ self_introduction ],
    "email" => %i[ email current_password ],
    "password" => %i[ password password_confirmation current_password ]
  }.freeze

  # ログインに使う情報は、現在のパスワードを確かめてから変える
  PASSWORD_REQUIRED_FIELDS = %w[ email password ].freeze

  before_action :authenticate_user!, only: [ :edit, :update ]

  # 登録できなかったときは、通知でも知らせる（理由は入力欄の上に出す）
  def create
    super do |user|
      flash.now[:alert] = t("users.sign_up_failed") unless user.persisted?
    end
  end

  # 編集はマイページで行う（前の編集画面を開いた人を案内する）
  def edit
    redirect_to user_path(current_user)
  end

  # 1項目ずつ変える
  def update
    field = params[:field].to_s
    return redirect_to(user_path(current_user)) unless EDITABLE_FIELDS.key?(field)

    self.resource = User.find(current_user.id) # 保存できなかったときに、ヘッダーの名前などが変わらないように分ける
    if update_field(field)
      bypass_sign_in(resource, scope: resource_name) if field == "password" # パスワードを変えても、ログインしたままにする
      redirect_to user_path(resource), notice: t("users.profile.updated", field: t("users.profile.fields.#{field}")), status: :see_other
    else
      @form_user = resource # Deviseは @user に編集中の内容を入れるので、先に取り出す
      @user = current_user
      @study_logs = @user.study_logs
      @editing = field
      render "users/show", status: :unprocessable_content
    end
  end

  # 退会は、本人の確認がある画面だけで受け付ける
  def destroy
    redirect_to confirm_withdrawal_user_path(current_user), status: :see_other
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

  private

  def update_field(field)
    values = params.fetch(:user, {}).permit(*EDITABLE_FIELDS.fetch(field))
    return resource.update(values) unless PASSWORD_REQUIRED_FIELDS.include?(field)

    # 空のままだと「変更なし」として成功してしまうので、先に確かめる
    if field == "password" && values[:password].blank?
      resource.errors.add(:password, :blank)
      return false
    end
    values[:password_confirmation] ||= "" if field == "password"
    resource.update_with_password(values)
  end
end
