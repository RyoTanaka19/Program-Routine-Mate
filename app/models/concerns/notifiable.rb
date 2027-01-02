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
    # 画面を開いている人に、届いたことだけを知らせる（中身は画面が取りに来る）
    ActionCable.server.broadcast("notification_channel_#{recipient.id}", { id: saved.id })
  rescue StandardError => e
    # 通知がうまくいかなくても、コメントやいいねはそのまま残す
    Rails.logger.error("[Notifiable] 通知のエラー: #{e.class} #{e.message}")
  end
end
