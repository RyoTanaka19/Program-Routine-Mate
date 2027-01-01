class NotificationsController < ApplicationController
  before_action :authenticate_user!

  # 読んだものも含めて、新しい順
  def index
    @notifications = Notification.with_sources(current_user.notifications.newest.page(params[:page]).per(10))
  end

  # ベルの中身と、まだ読んでいない数
  def latest
    @notifications = Notification.with_sources(current_user.notifications.newest.limit(Notification::LATEST))
    render formats: :turbo_stream
  end

  # 読んだことにして、その投稿やバッジを開く
  def update
    notification = current_user.notifications.find_by(id: params[:id])
    return redirect_to notifications_path, alert: t("notifications.gone"), status: :see_other unless notification

    notification.read!
    redirect_to notification.badge? ? study_badges_path : study_log_path(notification.source.study_log), status: :see_other
  end

  def read_all
    current_user.notifications.unread.update_all(read_at: Time.current)
    redirect_to notifications_path, status: :see_other
  end
end
