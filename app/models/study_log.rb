class StudyLog < ApplicationRecord
  mount_uploader :image, StudyLogsImageUploader
  belongs_to :user
  belongs_to :study_genre
  has_many :study_likes, dependent: :destroy
  has_many :study_liked_users, through: :study_likes, source: :user
  has_many :study_comments, dependent: :destroy
  has_many :study_challenges, dependent: :destroy

  validates :content, presence: true
  validates :text, presence: true
  validates :date, presence: true

  validate :genre_must_be_own

  # バッジ付与をStudyBadgeServiceに委譲
  after_create :assign_badges

  def self.ransackable_attributes(auth_object = nil)
    [ "content", "study_genre_id" ]
  end

  def self.ransackable_associations(auth_object = nil)
    [ "study_genre" ]
  end

  def ai_prompt
    "ジャンル: #{study_genre&.display_name}\n学習内容: #{content}\n学んだこと: #{text}"
  end

  private

  # ほかの人のジャンルには、記録を付けられない
  def genre_must_be_own
    errors.add(:study_genre, "は自分のものを選んでください") if study_genre_id_changed? && study_genre && study_genre.user_id != user_id
  end

  # バッジをStudyBadgeServiceに委譲
  def assign_badges
    StudyBadgeService.new(user).assign_badges
  end
end
