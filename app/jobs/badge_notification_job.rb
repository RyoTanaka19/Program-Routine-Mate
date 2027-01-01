class BadgeNotificationJob < ApplicationJob
  queue_as :default

  def perform(badge_id, user_id)
    badge = StudyBadge.find_by(id: badge_id)
    user  = User.find_by(id: user_id)

    unless badge && user
      Rails.logger.warn("バッジまたはユーザーが見つかりません: badge_id=#{badge_id}, user_id=#{user_id}")
      return
    end

    message = "🎉 #{user.name}さんが「#{badge.name}」バッジを獲得しました！"

    begin
      broadcast_browser_notification(user.id, message)
    rescue => e
      Rails.logger.error("ブラウザ通知送信エラー: #{e.class} - #{e.message}")
    end
  end

  private

  def broadcast_browser_notification(user_id, message)
    ActionCable.server.broadcast("notification_channel_#{user_id}", { message: message })
  end
end
