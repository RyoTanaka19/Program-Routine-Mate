# 短い時間に、同じことを何回したかを数える
class AttemptLimiter
  def initialize(key, max:, period:)
    @count_key = "attempts:#{key}:count"
    @until_key = "attempts:#{key}:until"
    @max = max
    @period = period
  end

  # 回数が上限に達していれば、もう一度試せるまでの秒数を返す（まだなら nil）
  def seconds_left
    return if Rails.cache.read(@count_key, raw: true).to_i < @max

    ends_at = Rails.cache.read(@until_key)
    [ (ends_at - Time.current.to_f).ceil, 1 ].max if ends_at
  end

  # 数え始めてから決めた時間がたつと、0回に戻る
  def hit
    Rails.cache.write(@until_key, @period.from_now.to_f, expires_in: @period, unless_exist: true)
    Rails.cache.increment(@count_key, 1, expires_in: @period)
  end

  def clear
    Rails.cache.delete(@count_key)
    Rails.cache.delete(@until_key)
  end
end
