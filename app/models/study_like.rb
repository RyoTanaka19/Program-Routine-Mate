class StudyLike < ApplicationRecord
  include Notifiable

  belongs_to :user
  belongs_to :study_log

  validates :user_id, uniqueness: { scope: :study_log_id }

  private

  # 自分の投稿なら、通知しない
  def notification_recipient
    study_log.user unless study_log.user_id == user_id
  end
end
