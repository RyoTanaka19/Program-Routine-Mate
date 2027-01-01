# お問い合わせがあったことを、運営者に知らせるメール
class ContactMailer < ActionMailer::Base
  def received(contact)
    @contact = contact

    mail(
      to: ENV.fetch("CONTACT_TO_ADDRESS"),
      from: Devise.mailer_sender,
      # 「返信」を押すと、お問い合わせをした人に届くようにする
      reply_to: email_address_with_name(contact.email, contact.name),
      subject: "【ProgramRoutineMate】お問い合わせが届きました"
    )
  end
end
