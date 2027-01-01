class StudyGenresController < ApplicationController
  before_action :authenticate_user!, only: [ :new, :create, :edit, :update ]

  def index
    raw_stats = StudyGenre
                  .joins(:study_logs)
                  .select("study_genres.name, COUNT(study_logs.id) AS post_count, COUNT(DISTINCT study_logs.user_id) AS user_count")
                  .group("study_genres.name")

    @genre_stats = raw_stats.map do |record|
      display_name = DISPLAY_NAME_MAP[record.name] || record.name

      {
        name: display_name,
        post_count: record.post_count,
        user_count: record.user_count
      }
    end.sort_by { |stat| -stat[:user_count] }
  end

  def new
    @study_genre = current_user.study_genres.new
    set_study_genres
  end

  def create
    unless can_create_new_genre?
      return add_flash_and_respond(t("study_genres.errors.create_condition_not_met"), :respond_with_create_error)
    end

    if genre_name_exists?(study_genre_params[:name])
      return add_flash_and_respond(t("study_genres.errors.duplicate_name"), :respond_with_create_error)
    end

    @study_genre = current_user.study_genres.new(study_genre_params)

    if @study_genre.save
      respond_to do |format|
        format.html { redirect_to new_study_log_path(study_genre_id: @study_genre.id), notice: t("study_genres.notices.created") }
        format.json { render json: { success: true, study_genre_id: @study_genre.id } }
      end
    else
      respond_with_create_error
    end
  end

  def edit
    set_study_genres
    @study_genre = current_user.study_genres.find(params[:id])
  end

  def update
    @study_genre = current_user.study_genres.find(params[:id])
    new_name = study_genre_params[:name]

    if @study_genre.name == new_name
      return add_flash_and_respond(t("study_genres.errors.no_change"), :respond_with_update_error)
    end

    same_genre = current_user.study_genres.find_by(name: new_name)
    if same_genre
      key = active_study_genres.include?(same_genre) ? "duplicate_name" : "used_before"
      return add_flash_and_respond(t("study_genres.errors.#{key}"), :respond_with_update_error)
    end

    # 記録があるジャンルは残し、新しいジャンルを作って1日目から始める
    @study_genre = current_user.study_genres.new if @study_genre.study_logs.exists?

    if @study_genre.update(name: new_name)
      flash[:notice] = t("study_genres.notices.updated")
      redirect_to new_study_log_path(study_genre_id: @study_genre.id)
    else
      add_flash_and_respond(t("study_genres.errors.update_failed"), :respond_with_update_error)
    end
  end

  def show
    @study_genre = StudyGenre.find_by(id: params[:id])

    if @study_genre.nil?
      flash[:alert] = t("study_genres.errors.not_found")
      redirect_to study_genres_path
      return
    end

    @wikipedia_summary = begin
      WikipediaFetcher.fetch_summary(@study_genre.name)
    rescue StandardError => e
      Rails.logger.error("[WikipediaFetcher] Failed to fetch summary for #{@study_genre.name}: #{e.message}")
      nil
    end

    respond_to do |format|
      format.html
      format.json do
        if current_user.nil?
          render json: {}, status: :unauthorized
          return
        end

        logs_by_date = @study_genre.study_logs
                                   .where(user: current_user)
                                   .group("DATE(created_at)")
                                   .order("DATE(created_at)")
                                   .count

        logs_by_date_formatted = logs_by_date.transform_keys { |date| date.strftime("%Y-%m-%d") }
        render json: logs_by_date_formatted
      end
    end
  end

  private

  DISPLAY_NAME_MAP = {
    "PHP_(プログラミング言語)" => "PHP"
    # 今後他にあればここに追加可能
  }.freeze

  def set_study_genres
    @study_genres = active_study_genres
    @can_add_genre = @study_genres.size < 3 && can_create_new_genre?
  end

  # 今取り組んでいるジャンルと、21日を達成したジャンル（途中で変更した前のジャンルは除く）
  def active_study_genres
    current, *others = current_user.study_genres.order(created_at: :desc, id: :desc).to_a
    [ current, *others.select(&:achieved?) ].compact
  end

  def can_create_new_genre?
    last_genre = current_user.study_genres.order(created_at: :desc, id: :desc).first
    last_genre.nil? || last_genre.achieved?
  end

  def genre_name_exists?(name)
    current_user.study_genres.exists?(name: name)
  end

  def add_flash_and_respond(alert_message, method)
    flash.now[:alert] = alert_message
    send(method)
  end

  def respond_with_create_error
    set_study_genres
    respond_to do |format|
      format.html { render :new, status: :unprocessable_content }
      format.turbo_stream { render turbo_stream: turbo_stream.replace("flash_messages", partial: "shared/flash_messages") }
      format.json { render json: { success: false, errors: [ flash.now[:alert] ] }, status: :unprocessable_content }
    end
  end

  def respond_with_update_error
    set_study_genres
    respond_to do |format|
      format.html { render :edit, status: :unprocessable_content }
      format.turbo_stream { render "study_genres/update" }
    end
  end

  def study_genre_params
    params.require(:study_genre).permit(:name)
  end

  # Deviseを使っていない場合は以下も実装
  def authenticate_user!
    unless current_user
      redirect_to new_user_session_path, alert: t("devise.failure.unauthenticated")
    end
  end
end
