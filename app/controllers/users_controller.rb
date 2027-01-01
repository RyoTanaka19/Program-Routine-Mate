class UsersController < ApplicationController
  before_action :authenticate_user!

  def show
    @user = User.find(params[:id]) # ユーザーが見つからなければ例外が発生
    @study_logs = @user.study_logs.newest.page(params[:page]).per(10)
    @editing = params[:edit] if @user == current_user
  rescue ActiveRecord::RecordNotFound
    redirect_to(root_path, alert: t("users.not_found"))
  end

  # 今週学習した人
  def companions
    @companions = WeeklyCompanions.new(page: params[:page])
    @recorded_today = current_user.study_logs.exists?(date: Time.zone.today)
  end

  # 退会の確認画面
  def confirm_withdrawal
  end

  # 本人だと確かめてから、登録と記録をすべて消す
  def withdraw
    @withdrawal_error = withdrawal_error
    return render :confirm_withdrawal, status: :unprocessable_content if @withdrawal_error

    current_user.destroy!
    reset_session
    redirect_to root_path, notice: t("withdrawal.completed"), status: :see_other
  end

  private

  def withdrawal_error
    if current_user.provider.present?
      t("withdrawal.not_agreed") unless params[:agreed] == "1"
    elsif !current_user.valid_password?(params[:current_password].to_s)
      t("withdrawal.wrong_password")
    end
  end
end
