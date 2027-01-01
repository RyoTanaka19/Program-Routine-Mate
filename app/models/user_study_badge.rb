class UserStudyBadge < ApplicationRecord
  include Notifiable

  belongs_to :user
  belongs_to :study_badge

  private

  def notification_recipient
    user
  end
end
