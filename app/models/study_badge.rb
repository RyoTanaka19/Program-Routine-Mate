class StudyBadge < ApplicationRecord
  has_many :user_study_badges
  has_many :users, through: :user_study_badges

  # 21日達成だけを「バッジ」、ほかは「スタンプ」と呼ぶ
  def kind
    name == I18n.t(StudyBadgeService::BADGES[StudyBadgeService::GOAL]) ? I18n.t("study_badges.badge") : I18n.t("study_badges.stamp")
  end
end
