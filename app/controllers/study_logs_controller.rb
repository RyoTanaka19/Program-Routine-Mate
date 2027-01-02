class StudyLogsController < ApplicationController
  before_action :login_again, only: [ :create, :update ], unless: :user_signed_in?
  before_action :authenticate_user!, except: [ :show, :index, :autocomplete ]
  before_action :set_study_log, only: [ :edit, :update, :destroy ]
  before_action :set_study_genre_from_log_or_user, only: [ :new, :edit ]
  rescue_from ActiveRecord::RecordNotFound, with: :record_not_found
  rescue_from ActionController::InvalidAuthenticityToken, with: :login_again

  def new
    if @study_genre.nil?
      redirect_to new_study_genre_path, alert: t("study_logs.alerts.set_genre_first")
      return
    end

    @study_log = StudyLog.new(study_genre_id: @study_genre.id)
  end

  def create
    @study_genre = find_or_last_study_genre

    if @study_genre.nil?
      @study_log = current_user.study_logs.new(study_log_params)
      respond_to do |format|
        format.html do
          redirect_to new_study_genre_path, alert: t("study_logs.alerts.set_genre_first")
        end
        format.json { render_json_errors(@study_log, [ t("study_logs.alerts.genre_not_found") ]) }
      end
      return
    end

    @study_log = current_user.study_logs.new(study_log_params.merge(study_genre_id: @study_genre.id, date: Time.zone.today))
    UserStudyGenre.find_or_create_by(user: current_user, study_genre: @study_genre)

    respond_to do |format|
      if @study_log.save
        format.html { redirect_to new_study_log_study_challenge_path(@study_log), notice: created_message }
        format.json { render json: { success: true } }
      else
        format.html do
          flash.now[:alert] = t("study_logs.alerts.creation_failed")
          render :new, status: :unprocessable_content
        end
        format.json { render_json_errors(@study_log) }
      end
    end
  end

  def edit
    # @study_genre は before_action でセット済み
  end

  def update
    @study_genre = @study_log.study_genre || current_user.study_genres.last

    respond_to do |format|
      if @study_log.update(study_log_params)
        format.html { redirect_to study_logs_path, notice: t("study_logs.notices.updated") }
        format.json { render json: { success: true } }
      else
        format.html do
          flash.now[:alert] = t("study_logs.alerts.update_failed")
          render :edit, status: :unprocessable_content
        end
        format.json { render_json_errors(@study_log) }
      end
    end
  end

  def destroy
    @study_log.destroy
    redirect_to study_logs_path, notice: t("study_logs.notices.destroyed")
  end

  def index
    @q = StudyLog.ransack(build_search_params)
    @study_logs = @q.result(distinct: true)
                    .includes(:user, :study_genre, :study_liked_users)
                    .order(created_at: :desc)
                    .page(params[:page]).per(12) # 2・3・4列のどれでも、最後の段までそろう数
    @comment_counts = StudyComment.where(study_log_id: @study_logs.map(&:id)).group(:study_log_id).count
    @searched = build_search_params.values.any?(&:present?)
    @current_genre = current_user&.current_genre
    @review_log = current_user&.study_log_to_review
    @weekly_people = StudyLog.this_week.distinct.count(:user_id) unless @searched
  end

  def autocomplete
    return render json: [] if build_search_params.empty?

    @q = StudyLog.ransack(build_search_params)
    begin
      @study_logs = @q.result(distinct: true).limit(10)
      render json: @study_logs.as_json(only: [ :content ])
    rescue ActiveRecord::StatementInvalid => e
      Rails.logger.error "[AutocompleteError] #{e.class}: #{e.message}\n#{e.backtrace.join("\n")}"
      render json: { error: t("study_logs.alerts.search_error") }, status: 500
    end
  end

  def show
    @study_log = StudyLog.find(params[:id])
    @study_comment = StudyComment.new
    @study_comments = @study_log.study_comments.includes(:user).order(:created_at, :id)
    prepare_meta_tags(@study_log)
  end

  private

  # 書いている間にログインが切れたとき。書いた内容はブラウザに残っているので、元の画面に戻ると入る
  # （別のタブでログインし直したときは、ログインしたままでもここに来る）
  def login_again(error = nil)
    unless request.format.html?
      raise error if error
      return # ログインの確認（authenticate_user!）に任せる
    end

    form_path = params[:id] ? edit_study_log_path(params[:id], restore: 1) : new_study_log_path(restore: 1)
    return redirect_to form_path, alert: t("study_logs.alerts.send_again") if user_signed_in?

    store_location_for(:user, form_path)
    redirect_to new_user_session_path, alert: t("study_logs.alerts.login_expired")
  end

  def set_study_log
    @study_log = current_user.study_logs.find(params[:id])
  end

  def set_study_genre_from_log_or_user
    @study_genre = @study_log&.study_genre || current_user.current_genre
  end

  # バッジをもらったときは、その場で知らせる
  def created_message
    days = @study_log.earned_badge_days
    [ t("study_logs.notices.created"), (t("study_logs.notices.earned_badge", days: days, kind: t(days == StudyBadgeService::GOAL ? "study_badges.badge" : "study_badges.stamp")) if days) ].compact.join("\n")
  end

  def find_or_last_study_genre
    current_user.study_genres.find_by(id: params.dig(:study_log, :study_genre_id)) || current_user.current_genre
  end

  def render_json_errors(record, custom_messages = nil)
    render json: { success: false, errors: custom_messages || record.errors.full_messages }, status: :unprocessable_content
  end

  def record_not_found
    flash[:alert] = t("study_logs.alerts.record_not_found")
    redirect_to study_logs_path
  end

  def build_search_params
    # URLの検索条件が壊れているときは、条件なしとして扱う
    search_params = params[:q].is_a?(ActionController::Parameters) ? params[:q].permit(:study_genre_name_eq, :content_cont).to_h : {}
    search_params[:study_genre_id_eq] = params[:study_genre_id] if params[:study_genre_id].present?
    search_params
  end

  def study_log_params
    params.require(:study_log).permit(:content, :text, :image, :image_cache, :study_genre_id, :remove_image)
  end

  def prepare_meta_tags(study_log)
    image_url = if study_log.image.present?
                  study_log.image.url.to_s
    else
                  "#{request.base_url}/images/ogp.png?text=#{CGI.escape(study_log.content)}"
    end

    set_meta_tags og: {
                    site_name: "ProgramRoutineMate",
                    title: study_log.content,
                    description: t("study_logs.meta.description"),
                    type: "website",
                    url: request.original_url,
                    image: image_url,
                    locale: "ja-JP"
                  },
                  twitter: {
                    card: "summary_large_image",
                    site: "@58a_tanaka_ryo",
                    image: image_url
                  }
  end
end
