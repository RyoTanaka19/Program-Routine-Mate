# 学習した日を、1か月ごとに見るためのカレンダー
class StudyCalendar
  attr_reader :month, :selected

  # month は "2027-01"、day は "2027-01-05" の形。おかしな値や先の月なら、今月を出す
  def initialize(user, month: nil, day: nil)
    @user = user
    @selected = parse(day)
    @month = (@selected || parse("#{month}-01") || today).beginning_of_month
    @month = today.beginning_of_month if @month > today || @month < first_month
  end

  # 月曜日から始まる週ごとの日付。ほかの月の日は nil にする
  def weeks
    (month.beginning_of_week..month.end_of_month.end_of_week)
      .map { |date| date if date.month == month.month }.each_slice(7).to_a
  end

  def recorded?(date)
    logs_by_date.key?(date)
  end

  # その日に学習したジャンルの名前
  def genre_names(date)
    logs_by_date.fetch(date, []).filter_map { |log| log.study_genre&.display_name }.uniq
  end

  def days_count
    logs_by_date.size
  end

  def selected_logs
    logs_by_date.fetch(selected, [])
  end

  # 最初の記録がある月より前と、来月より先には進まない
  def previous_month
    month.prev_month if month > first_month
  end

  def next_month
    month.next_month if month < today.beginning_of_month
  end

  def empty?
    first_date.nil?
  end

  private

  def today
    Time.zone.today
  end

  def first_date
    return @first_date if defined?(@first_date)

    @first_date = @user.study_logs.minimum(:date)
  end

  def first_month
    (first_date || today).beginning_of_month
  end

  def logs_by_date
    @logs_by_date ||= @user.study_logs.where(date: month..month.end_of_month)
                           .includes(:study_genre).order(:created_at, :id).group_by(&:date)
  end

  def parse(text)
    Date.strptime(text.to_s, "%Y-%m-%d")
  rescue Date::Error
    nil
  end
end
