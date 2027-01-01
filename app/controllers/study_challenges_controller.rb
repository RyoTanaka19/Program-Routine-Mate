class StudyChallengesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_study_log, only: [ :new, :create ]

  def new
    # 「挑戦しますか？」と尋ねる画面
    @questions_left = current_user.ai_questions_left
  end

  def create
    # 続けて押されても数え間違えないよう、本人の分は1つずつ順番に進める
    current_user.with_lock do
      if (made = @study_log.study_challenges.where(review: review?).last)
        redirect_to study_challenge_path(made), notice: t("study_challenges.create.already_made")
      elsif current_user.ai_questions_left.zero?
        redirect_to study_logs_path, alert: t("study_challenges.create.limit", count: User::AI_QUESTIONS_PER_DAY)
      elsif review? && current_user.study_log_to_review != @study_log
        redirect_to study_logs_path, alert: t("study_challenges.review.not_now")
      else
        make_question
      end
    end
  end

  def show
    @study_challenge = current_user.study_challenges.find(params[:id])
    @study_log = @study_challenge.study_log
    @question_only = @study_challenge.question_text
  end

  private

  def make_question
    made = QuestionMaker.call(@study_log)
    return redirect_to(study_logs_path, alert: t("study_challenges.create.fail_generate")) unless made

    current_user.count_ai_question!
    study_challenge = @study_log.study_challenges.create!(**made, review: review?)
    redirect_to study_challenge_path(study_challenge), notice: t("study_challenges.create.success")
  end

  # 数日前の記録の復習か
  def review?
    params[:review].present?
  end

  def set_study_log
    @study_log = current_user.study_logs.find(params[:study_log_id])
  end
end
