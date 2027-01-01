class User < ApplicationRecord
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable,
         :omniauthable, omniauth_providers: %i[ google_oauth2 ]

  # メールアドレスで登録した人は uid が空なので、空どうしは比べない
  validates :uid, uniqueness: { scope: :provider, message: "このアカウントはすでに登録されています。" }, allow_nil: true



 def self.from_omniauth(auth)
  # providerとuidで既存ユーザーを探す
  user = find_by(provider: auth.provider, uid: auth.uid)

  return user if user.present?

  # メールアドレスが提供されている場合、メールアドレスでユーザーを探す
  if auth.info.email.present?
    user = find_by(email: auth.info.email.downcase)

    if user.present?
      # メールアドレスが一致した場合、同じユーザーを返す
      user.link_provider!(auth) if user.provider.blank?
      return user
    end
  end

  # メールアドレスが異なる場合、uidとproviderが一致する別のユーザーがいない場合のみ新規作成
  user = create do |u|
    u.provider = auth.provider
    u.uid = auth.uid
    u.email = auth.info.email.presence || "#{auth.uid}-#{auth.provider}@example.com"
    u.password = Devise.friendly_token[0, 20]
    u.password_confirmation = u.password
    u.name = auth.info.name.presence&.first(NAME_MAX_LENGTH) || "Guest"
  end
  user
end

  # メールアドレスとパスワードで作られた登録に、Googleなどのアカウントをつなぐ
  #
  # メールアドレスを確かめていない登録は、他人が先に作ったものかもしれない。
  # そのため、前のパスワードを使えなくしてからつなぐ
  # （Deviseは、パスワードが変わると、ログイン中の端末もログアウトにする）
  def link_provider!(auth)
    update!(
      provider: auth.provider,
      uid: auth.uid,
      password: Devise.friendly_token,
      remember_created_at: nil
    )
  end

  mount_uploader :profile_image, ProfileImageUploader

  has_many :study_likes, dependent: :destroy
  has_many :study_liked_study_logs, through: :study_likes, source: :study_log
  has_many :study_logs, dependent: :destroy
  has_many :study_reminders, dependent: :destroy
  has_many :user_study_badges, dependent: :destroy
  has_many :study_badges, through: :user_study_badges
  has_many :study_comments, dependent: :destroy
  has_many :study_genres, dependent: :destroy
  has_many :study_answers, dependent: :destroy
  has_many :study_challenges, through: :study_logs

  NAME_MAX_LENGTH = 20

  validates :name, presence: true
  validates :name, length: { maximum: NAME_MAX_LENGTH }, if: :name_changed?
  validates :email, presence: true, uniqueness: { case_sensitive: false }
  validate :email_must_be_deliverable, if: :email_changed?

  # パスワードバリデーションをスキップするためのアクセサ
  attr_accessor :skip_password_validation
  validates :password, presence: true, on: :create, unless: :skip_password_validation

  validates :password, length: { in: Devise.password_length }, allow_blank: true
  validates :password, confirmation: { message: "が一致しません" }, on: [ :create, :update ], unless: :skip_password_validation
  validates :password_confirmation, presence: true, on: [ :create ], unless: :skip_password_validation

  # 新規登録の画面で、規約への同意にチェックを入れたか（画面から登録したときだけ確かめる）
  attr_accessor :terms_agreed
  validates :terms_agreed, acceptance: { message: "に同意してください" }, on: :create

  AI_QUESTIONS_PER_DAY = 5

  # 今日、あと何問をAIに作ってもらえるか
  def ai_questions_left
    used = ai_questions_on == Time.zone.today ? ai_questions_count : 0
    [ AI_QUESTIONS_PER_DAY - used, 0 ].max
  end

  def count_ai_question!
    used = AI_QUESTIONS_PER_DAY - ai_questions_left
    update_columns(ai_questions_on: Time.zone.today, ai_questions_count: used + 1)
  end

  # オブジェクトが自身かどうかを確認
  def own?(object)
    id == object&.user_id
  end


 def self.studied_logs_days_ranking
    joins(:study_logs)
      .select("users.*, COUNT(DISTINCT DATE(study_logs.date)) AS posted_days_count")
      .group("users.id")
      .order("posted_days_count DESC")
  end

  # 学習ログの日付ごとの貢献データを取得
  def contribution_graph_data
    study_logs
      .group("DATE(created_at)")
      .order("DATE(created_at)")
      .count
      .map { |date, total_study_time| { date: date.to_s, total: total_study_time } }
  end

  private

  # 届かないメールアドレスでは、パスワードを忘れたときに決め直せない
  def email_must_be_deliverable
    return if email.blank?

    if !email.match?(Devise.email_regexp)
      errors.add(:email, "の形が正しくありません")
    elsif !(new_record? && from_google?) && !MailDomain.accepts_mail?(email.split("@").last)
      errors.add(:email, "に届かない可能性があります。@の後ろをご確認ください")
    end
  end

  def from_google?
    provider == "google_oauth2"
  end
end
