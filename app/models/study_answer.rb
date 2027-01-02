class StudyAnswer < ApplicationRecord
  CHOICES = %w[A B C D].freeze

  belongs_to :study_challenge
  belongs_to :user
  validates :user_answer, presence: { message: "を選択してください" }

  # 解説の理由の部分だけ（正解は、選択肢の印で分かるため）。理由がなければ、そのまま返す
  def reason
    explanation.to_s.sub(/\A正解は「.*」です。\n+/, "")
  end

  def correct?
    user_answer == correct_answer
  end
end
