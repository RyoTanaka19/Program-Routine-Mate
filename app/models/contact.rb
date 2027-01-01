# お問い合わせ（運営者にメールで送るだけで、データベースには保存しない）
class Contact
  include ActiveModel::Model
  include ActiveModel::Attributes

  NAME_MAX_LENGTH = 50
  MESSAGE_MAX_LENGTH = 1000

  attribute :name, :string
  attribute :email, :string
  attribute :message, :string

  # 名前はメールの宛名に使うため、改行は入れられないようにする
  validates :name, presence: true, length: { maximum: NAME_MAX_LENGTH }, format: { without: /[\r\n]/, allow_blank: true }
  validates :message, presence: true, length: { maximum: MESSAGE_MAX_LENGTH }
  validates :email, presence: true, length: { maximum: 255 }
  validate :email_must_be_deliverable, if: -> { email.present? }

  # ブラウザは改行を2文字で送るので、画面の文字数と同じ数え方にする
  def message=(value)
    super(value.to_s.gsub("\r\n", "\n"))
  end

  private

  # 届かないメールアドレスでは、返信できない
  def email_must_be_deliverable
    if !email.match?(Devise.email_regexp)
      errors.add(:email, "の形が正しくありません")
    elsif !MailDomain.accepts_mail?(email.split("@").last)
      errors.add(:email, "に届かない可能性があります。@の後ろをご確認ください")
    end
  end
end
