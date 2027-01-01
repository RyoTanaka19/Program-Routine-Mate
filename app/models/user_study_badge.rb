class UserStudyBadge < ApplicationRecord
  include Notifiable

  belongs_to :user
  belongs_to :study_badge
  belongs_to :study_genre, optional: true # どのジャンルでもらったか

  private

  def notification_recipient
    user
  end
end
