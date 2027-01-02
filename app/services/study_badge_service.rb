# 1つのジャンルで記録した日数に応じて、ジャンルごとにバッジを渡す（休んでも日数は減らない）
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

  attr_reader :genre

  # 画面に並べる分。今のジャンルを先頭に、前に記録したジャンルを新しい順に続ける
  def self.cards(user)
    current = user.current_genre
    past = user.study_genres.where.not(id: current&.id).order(created_at: :desc, id: :desc).to_a
    past.select! { |genre| genre.study_logs.exists? || genre.user_study_badges.exists? }
    [ current, *past ].map { |genre| new(user, genre) }
  end

  # 21日達成のバッジをもらったジャンル（達成した順）
  def self.achieved_genres(user)
    StudyGenre.where(user: user).joins(user_study_badges: :study_badge)
              .where(study_badges: { name: I18n.t(BADGES[GOAL]) }).order("user_study_badges.earned_at", :id)
  end

  # まだジャンルを決めていない人は、genre が nil になる
  def initialize(user, genre)
    @user = user
    @genre = genre
  end

  # 新しく渡したバッジの日数を返す
  def assign_badges
    BADGES.select { |days, name_key| recorded_days >= days && assign_badge(days, name_key) }.keys
  end

  # このジャンルのバッジ（まだもらっていないものも含む）
  def items
    @items ||= begin
      earned = @user.user_study_badges.where(study_genre: @genre).includes(:study_badge)
                    .to_h { |b| [ b.study_badge.name, b.earned_at || b.created_at ] }

      BADGES.merge(RETIRED_BADGES).sort.filter_map do |days, name_key|
        name = I18n.t(name_key)
        next if RETIRED_BADGES.key?(days) && !earned.key?(name)

        Item.new(days: days, name: name, earned_at: earned[name], days_left: [ days - recorded_days, 0 ].max)
      end
    end
  end

  def next_item
    items.find { |item| !item.earned? }
  end

  # このジャンルで記録した日数
  def recorded_days
    @recorded_days ||= @genre ? @genre.continuous_days : 0
  end

  private

  # 新しく渡したときだけ、渡したバッジを返す
  def assign_badge(days, name_key)
    # 前からあるバッジと二重にならないように、名前だけで探す
    badge = StudyBadge.find_or_create_by!(name: I18n.t(name_key)) do |b|
      b.description = I18n.t("study_badges.description", days: days)
      b.icon = "" # 絵は使わず、画面で日数を大きく出す
    end
    return if @user.user_study_badges.exists?(study_badge: badge, study_genre: @genre)

    @user.user_study_badges.create!(study_badge: badge, study_genre: @genre, earned_at: Time.current)
  rescue StandardError => e
    Rails.logger.error("[StudyBadgeService] バッジ付与のエラー: #{e.message}")
    nil
  end
end
