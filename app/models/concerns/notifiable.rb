# 作られたときに、相手への通知を残す（元のデータが消えたら、通知も消える）
# 使うモデルでは、受け取る人を返す notification_recipient を用意する（届けないときは nil）
module Notifiable
  extend ActiveSupport::Concern

  included do
    has_one :notification, as: :source, dependent: :delete
    after_create_commit :notify
  end

  private

  def notify
    recipient = notification_recipient
    return unless recipient

    saved = create_notification!(user: recipient)
    NotificationJob.perform_later(saved.id)
  rescue StandardError => e
    # 通知がうまくいかなくても、コメントやいいねはそのまま残す
    Rails.logger.error("[Notifiable] 通知のエラー: #{e.class} #{e.message}")
  end
end
