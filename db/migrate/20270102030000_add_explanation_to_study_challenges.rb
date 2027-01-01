# 解説は、問題と一緒に作って残しておく
class AddExplanationToStudyChallenges < ActiveRecord::Migration[8.1]
  def change
    add_column :study_challenges, :explanation, :text
  end
end
