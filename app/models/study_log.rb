class StudyLog < ApplicationRecord
  CONTENT_MAX_LENGTH = 100
  TEXT_MAX_LENGTH = 2000 # AIに送る量にもかかわる

  mount_uploader :image, StudyLogsImageUploader
  belongs_to :user
  belongs_to :study_genre
  has_many :study_likes, dependent: :destroy
  has_many :study_liked_users, through: :study_likes, source: :user
  has_many :study_comments, dependent: :destroy
  has_many :study_challenges, dependent: :destroy

  # 上限を決める前の長い記録も、ほかの欄は直せるように、変えたときだけ調べる
  validates :content, presence: true, length: { maximum: CONTENT_MAX_LENGTH, if: :content_changed? }
  validates :text, presence: true, length: { maximum: TEXT_MAX_LENGTH, if: :text_changed? }
  validates :date, presence: true

  validate :genre_must_be_own

  # 学習した日が新しい順
  scope :newest, -> { includes(:study_genre).order(date: :desc, id: :desc) }

  # 今週（月曜日から本日まで）の記録
  scope :this_week, -> { where(date: Time.zone.today.beginning_of_week..Time.zone.today) }

  # バッジ付与をStudyBadgeServiceに委譲
  after_create :assign_badges

  # この記録でもらったバッジの日数（なければ nil）
  attr_reader :earned_badge_days

  # ブラウザは改行を2文字で送るので、画面の文字数と同じ数え方にする
  def text=(value)
    super(value&.gsub("\r\n", "\n"))
  end

  def self.ransackable_attributes(auth_object = nil)
    [ "content", "study_genre_id" ]
  end

  def self.ransackable_associations(auth_object = nil)
    [ "study_genre" ]
  end

  # AIに渡す、問題の材料（名前やメールアドレスは入れない）
  def ai_prompt
    <<~TEXT
      <record>
      ジャンル: #{study_genre.display_name}
      このジャンルの学習日数: #{study_genre.continuous_days}日
      学習内容: #{content}
      学んだこと: #{text}
      </record>

      前に出した問題:
      #{asked_questions.presence&.join("\n---\n") || "なし"}
    TEXT
  end

  private

  # 同じジャンルで、最近出した問題
  def asked_questions
    StudyChallenge.joins(:study_log).where(study_logs: { user_id: user_id, study_genre_id: study_genre_id })
                  .order(id: :desc).limit(5).filter_map { |challenge| challenge.question_body.truncate(300).presence }
  end

  # ほかの人のジャンルには、記録を付けられない
  def genre_must_be_own
    errors.add(:study_genre, "は自分のものを選んでください") if study_genre_id_changed? && study_genre && study_genre.user_id != user_id
  end

  # バッジをStudyBadgeServiceに委譲
  def assign_badges
    @earned_badge_days = StudyBadgeService.new(user, study_genre).assign_badges.max
  end
end
