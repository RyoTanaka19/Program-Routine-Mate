class StudyAnswer < ApplicationRecord
  CHOICES = %w[A B C D].freeze

  belongs_to :study_challenge
  belongs_to :user
  validates :user_answer, presence: { message: "を選択してください" }

  def correct?
    user_answer == correct_answer
  end
end
