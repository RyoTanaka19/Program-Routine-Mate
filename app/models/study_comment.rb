# app/models/study_comment.rb
class StudyComment < ApplicationRecord
  include Notifiable

  belongs_to :user
  belongs_to :study_log

  validates :text, presence: true

  private

  # 自分の投稿なら、通知しない
  def notification_recipient
    study_log.user unless study_log.user_id == user_id
  end
end
