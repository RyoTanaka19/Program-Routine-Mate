# AIに問題を作らせた回数（記録を消して作り直しても、回数が戻らないように利用者ごとに数える）
class AddAiQuestionCountsToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :ai_questions_count, :integer, null: false, default: 0
    add_column :users, :ai_questions_on, :date
  end
end
