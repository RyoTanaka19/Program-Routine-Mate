# 1つのジャンルで記録した日数に応じて、バッジを渡す（休んでも日数は減らない）
class StudyBadgeService
  GOAL = StudyGenre::REQUIRED_DAYS

  # 必要な日数 => バッジの名前
  BADGES = {
    1 => "study_badges.names.first_study_log",
    3 => "study_badges.names.three_days",
    7 => "study_badges.names.seven_days",
    14 => "study_badges.names.fourteen_days",
    GOAL => "study_badges.names.twenty_one_days"
  }.freeze

  # 今は渡していないバッジ（前にもらった人の画面にだけ出す）
  RETIRED_BADGES = {
    2 => "study_badges.names.two_days",
    5 => "study_badges.names.five_days"
  }.freeze

  Item = Struct.new(:days, :name, :earned_at, :days_left, keyword_init: true) do
    def earned? = earned_at.present?
    def goal? = days == GOAL
  end

  def initialize(user)
    @user = user
  end

  def assign_badges
    BADGES.each { |days, name_key| assign_badge(days, name_key) if recorded_days >= days }
  end

  # 画面に並べるバッジ（まだもらっていないものも含む）
  def items
    earned = @user.user_study_badges.includes(:study_badge).to_h { |b| [ b.study_badge.name, b.earned_at || b.created_at ] }

    BADGES.merge(RETIRED_BADGES).sort.filter_map do |days, name_key|
      name = I18n.t(name_key)
      next if RETIRED_BADGES.key?(days) && !earned.key?(name)

      Item.new(days: days, name: name, earned_at: earned[name], days_left: [ days - recorded_days, 0 ].max)
    end
  end

  private

  # いちばん長く続けたジャンルの、記録した日数
  def recorded_days
    @recorded_days ||= @user.study_logs.group(:study_genre_id).distinct.count(:date).values.max || 0
  end

  def assign_badge(days, name_key)
    # 前からあるバッジと二重にならないように、名前だけで探す
    badge = StudyBadge.find_or_create_by!(name: I18n.t(name_key)) do |b|
      b.description = I18n.t("study_badges.description", days: days)
      b.icon = "" # 絵は使わず、画面で日数を大きく出す
    end
    return if @user.user_study_badges.exists?(study_badge_id: badge.id)

    @user.user_study_badges.create!(study_badge: badge, earned_at: Time.current)
    BadgeNotificationJob.perform_later(badge.id, @user.id)
  rescue StandardError => e
    Rails.logger.error("[StudyBadgeService] バッジ付与または通知ジョブエラー: #{e.message}")
  end
end
