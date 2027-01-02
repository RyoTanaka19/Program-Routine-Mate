class StudyAnswersController < ApplicationController
  before_action :authenticate_user!
  before_action :set_study_challenge_and_log, except: :history

  # 前にあった回答の画面。今は、問題の画面でそのまま答える
  def answer
    redirect_to study_challenge_path(@study_challenge)
  end

  def submit_answer
    user_answer = study_answer_params[:user_answer]

    unless StudyAnswer::CHOICES.include?(user_answer)
      return redirect_to(study_challenge_path(@study_challenge), alert: t("study_answers.choose_answer"))
    end

    if @study_challenge.correct_answer.blank?
      redirect_to study_challenge_path(@study_challenge), alert: t("study_answers.explanation_missing")
      return
    end

    @study_answer = @study_challenge.study_answers.new(
      user_answer: user_answer,
      correct_answer: @study_challenge.correct_answer,
      explanation: @study_challenge.answer_explanation,
      user: current_user
    )

    if @study_answer.save
      redirect_to result_study_log_study_challenge_study_answers_path(@study_log, @study_challenge)
    else
      Rails.logger.error("StudyAnswer Save Failed: #{@study_answer.errors.full_messages.join(', ')}")
      redirect_to study_challenge_path(@study_challenge), alert: @study_answer.errors.full_messages.join("、")
    end
  end

  # 一覧から開いたときは、選んだ回答の結果を見せる。指定がなければ、いちばん新しい回答にする
  def result
    answers = current_user.study_answers.where(study_challenge: @study_challenge).order(created_at: :desc, id: :desc)
    @study_answer = answers.find_by(id: params[:answer]) || answers.first
    redirect_to study_challenge_path(@study_challenge), alert: t("study_answers.answer_not_found") unless @study_answer
  end

  def history
    @study_answers = current_user.study_answers.includes(study_challenge: { study_log: :study_genre })
                                 .order(created_at: :desc, id: :desc).page(params[:page]).per(10)
  end

  private

  def set_study_challenge_and_log
    @study_challenge = current_user.study_challenges.find_by(id: params[:study_challenge_id])
    unless @study_challenge
      redirect_to study_logs_path, alert: t("study_answers.challenge_not_found")
    else
      @study_log = @study_challenge.study_log
    end
  end

  def study_answer_params
    params.require(:study_answer).permit(:user_answer)
  end
end
