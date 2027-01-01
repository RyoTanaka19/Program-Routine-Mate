# 今週（月曜日から）学習を記録した人の一覧。順位は付けず、最後に記録した人から並べる
class WeeklyCompanions
  PER_PAGE = 20

  def initialize(page: 1)
    @page = page
  end

  # 1人につき、今週の最後の記録を1件ずつ
  def logs
    @logs ||= StudyLog.where(id: latest_ids).includes(:user, :study_genre)
                      .order(created_at: :desc, id: :desc).page(@page).per(PER_PAGE)
  end

  def count
    logs.total_count
  end

  def include?(user)
    this_week.exists?(user_id: user.id)
  end

  # その人が今取り組んでいるジャンルで、記録した日数
  def days(log)
    @days ||= StudyLog.where(study_genre_id: logs.map(&:study_genre_id)).group(:study_genre_id).distinct.count(:date)
    @days.fetch(log.study_genre_id, 0)
  end

  private

  def this_week
    today = Time.zone.today
    StudyLog.where(date: today.beginning_of_week..today)
  end

  def latest_ids
    this_week.select("DISTINCT ON (study_logs.user_id) study_logs.id").where.not(user_id: nil)
             .order(:user_id, created_at: :desc, id: :desc)
  end
end
