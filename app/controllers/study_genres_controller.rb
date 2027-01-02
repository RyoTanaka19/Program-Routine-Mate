class StudyGenresController < ApplicationController
  before_action :authenticate_user!, only: [ :new, :create, :edit, :update, :cancel ]

  # ジャンルを見比べて、その場で決める画面
  def index
    set_catalog
  end

  def new
    set_catalog
    render :index
  end

  def create
    unless can_create_new_genre?
      return add_flash_and_respond(t("study_genres.errors.create_condition_not_met"), :respond_with_create_error)
    end

    canceled = current_user.study_genres.where.not(canceled_at: nil).find_by(name: study_genre_params[:name])
    if canceled && !canceled.achieved?
      canceled.resume!
      return redirect_to new_study_log_path(study_genre_id: canceled.id), notice: t("study_genres.notices.created")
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
    current_user.study_genres.find(params[:id])
    set_catalog
    render :index
  end

  def update
    @study_genre = current_user.study_genres.find(params[:id])
    new_name = study_genre_params[:name]

    if @study_genre.name == new_name
      return add_flash_and_respond(t("study_genres.errors.no_change"), :respond_with_update_error)
    end

    same_genre = current_user.study_genres.find_by(name: new_name)
    if same_genre
      key = same_genre.achieved? ? "duplicate_name" : "used_before"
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

  # 選択中のジャンルを取り消す（記録とバッジは残る）
  def cancel
    genre = current_user.study_genres.find_by(id: params[:id])
    if genre.nil? || genre != current_user.current_genre || genre.achieved?
      return redirect_to study_genres_path, alert: t("study_genres.errors.cannot_cancel"), status: :see_other
    end

    genre.cancel!
    redirect_to study_genres_path, notice: t("study_genres.notices.canceled", name: genre.display_name), status: :see_other
  end

  def show
    @study_genre = StudyGenre.find_by(id: params[:id])

    if @study_genre.nil?
      flash[:alert] = t("study_genres.errors.not_found")
      redirect_to study_genres_path
      return
    end

    @study_logs = @study_genre.study_logs.newest.page(params[:page]).per(10)
  end

  private

  def set_catalog
    @current_genre = current_user&.current_genre
    @can_add_genre = @current_genre&.achieved?
    @previous_genre = current_user.study_genres.where(canceled_at: nil).where.not(id: @current_genre.id).order(created_at: :desc, id: :desc).first if @current_genre
    @groups = GenreCatalog.new(current_user).groups
  end

  def can_create_new_genre?
    last_genre = current_user.current_genre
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
    respond_to do |format|
      format.html { respond_with_update_error }
      format.json { render json: { success: false, errors: [ flash.now[:alert] ] }, status: :unprocessable_content }
    end
  end

  def respond_with_update_error
    set_catalog
    render :index, status: :unprocessable_content
  end

  def study_genre_params
    params.require(:study_genre).permit(:name)
  end
end
