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

  has_many :notifications, dependent: :delete_all
  has_many :study_likes, dependent: :destroy
  has_many :study_liked_study_logs, through: :study_likes, source: :study_log
  has_many :study_logs, dependent: :destroy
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

  AI_QUESTIONS_PER_DAY = 3 # 記録の問題と復習で2回。1回分の余裕を持たせる

  # 今日、あと何問をAIに作ってもらえるか
  def ai_questions_left
    used = ai_questions_on == Time.zone.today ? ai_questions_count : 0
    [ AI_QUESTIONS_PER_DAY - used, 0 ].max
  end

  def count_ai_question!
    used = AI_QUESTIONS_PER_DAY - ai_questions_left
    update_columns(ai_questions_on: Time.zone.today, ai_questions_count: used + 1)
  end

  REVIEW_DAYS = (3..7) # 何日前の記録を復習するか（忘れかけたころに思い出すと、覚えやすい）

  # 今日の復習にすすめる記録（復習は1日1問、1つの記録につき1回）
  def study_log_to_review
    today = study_challenges.reviews.where(created_at: Time.zone.today.all_day)
    return today.unanswered.first&.study_log if today.exists? # 作ったまま答えていなければ、続きから
    return if ai_questions_left.zero?

    study_logs.where(date: REVIEW_DAYS.max.days.ago.to_date..REVIEW_DAYS.min.days.ago.to_date)
              .where.not(id: study_challenges.reviews.select(:study_log_id)).order(:date, :id).first
  end

  # オブジェクトが自身かどうかを確認
  def own?(object)
    id == object&.user_id
  end

  # 今取り組んでいるジャンル（取り消していないもののうち、最後に設定したもの）
  def current_genre
    study_genres.where(canceled_at: nil).order(created_at: :desc, id: :desc).first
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
