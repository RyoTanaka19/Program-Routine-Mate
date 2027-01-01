# 数日前の記録から出した、復習の問題かどうか
class AddReviewToStudyChallenges < ActiveRecord::Migration[8.1]
  def change
    add_column :study_challenges, :review, :boolean, null: false, default: false
  end
end
