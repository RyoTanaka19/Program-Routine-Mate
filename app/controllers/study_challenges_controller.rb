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
      if (made = @study_log.study_challenges.last)
        redirect_to study_challenge_path(made), notice: t("study_challenges.create.already_made")
      elsif current_user.ai_questions_left.zero?
        redirect_to study_logs_path, alert: t("study_challenges.create.limit", count: User::AI_QUESTIONS_PER_DAY)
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
    ai_prompt = @study_log.ai_prompt
    question = OpenAiService.generate_question(ai_prompt, type: :multiple_choice)

    if question.blank?
      Rails.logger.warn("[AI生成失敗] study_log_id=#{@study_log.id}")
      return redirect_to(study_logs_path, alert: t("study_challenges.create.fail_generate"))
    end

    current_user.count_ai_question!
    study_challenge = @study_log.study_challenges.create!(ai_question: ai_prompt, user_response: question)
    redirect_to study_challenge_path(study_challenge), notice: t("study_challenges.create.success")
  end

  def set_study_log
    @study_log = current_user.study_logs.find(params[:study_log_id])
  end
end
