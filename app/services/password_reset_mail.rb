# パスワード再設定のメールを送る
class PasswordResetMail
  # 同じ宛先に送る数。他人のアドレスを入れて、迷惑なメールを何通も送られるのを防ぐ
  PER_MINUTE = 1
  PER_DAY = 10

  def initialize(email)
    @user = User.find_for_authentication(email: email)
  end

  # 送れなかったときだけ false を返す
  # （登録がないときや、送りすぎで止めたときは true。違いを画面に出すと、登録しているかを調べられてしまう）
  def deliver
    return true if @user.nil? || limits.any?(&:seconds_left)

    limits.each(&:hit)
    @user.send_reset_password_instructions
    true
  rescue StandardError => e
    Rails.logger.error("[PasswordResetMail] 送信できませんでした: #{e.class}")
    limits.each(&:clear) # すぐにもう一度試せるようにする
    false
  end

  private

  def limits
    @limits ||= [
      AttemptLimiter.new("password_mail:minute:#{@user.id}", max: PER_MINUTE, period: 1.minute),
      AttemptLimiter.new("password_mail:day:#{@user.id}", max: PER_DAY, period: 1.day)
    ]
  end
end
