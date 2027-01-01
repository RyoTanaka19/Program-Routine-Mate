# ログインに続けて失敗したときに、しばらく試せないようにする（パスワードの総当たりを防ぐ）
class LoginLimiter
  MAX_PER_SENDER = 5 # 同じメールアドレス・同じ接続元から、1分に失敗できる回数
  MAX_PER_EMAIL = 20 # 同じメールアドレスで、1時間に失敗できる回数（接続元を変えながら試されても止める）

  def initialize(email, ip)
    # メールアドレスそのものは、数える場所に残さない
    email_key = Digest::SHA256.hexdigest(email.to_s.strip.downcase)
    @limits = [
      AttemptLimiter.new("login:#{email_key}", max: MAX_PER_EMAIL, period: 1.hour),
      AttemptLimiter.new("login:#{email_key}:#{ip}", max: MAX_PER_SENDER, period: 1.minute)
    ]
  end

  def seconds_left
    @limits.filter_map(&:seconds_left).max
  end

  def failed
    @limits.each(&:hit)
  end

  def clear
    @limits.each(&:clear)
  end
end
