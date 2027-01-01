# 画面を開いている人に、新しい通知が届いたことを知らせる（中身は画面が取りに来る）
class NotificationJob < ApplicationJob
  queue_as :default

  def perform(notification_id)
    notification = Notification.find_by(id: notification_id)
    return unless notification

    ActionCable.server.broadcast("notification_channel_#{notification.user_id}", { id: notification.id })
  end
end
