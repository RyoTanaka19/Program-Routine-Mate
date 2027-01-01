# 時刻の予定と、予定から計算していた学習時間をなくす
class RemoveStudyReminders < ActiveRecord::Migration[8.1]
  def change
    remove_foreign_key :study_logs, :study_reminders
    remove_index :study_logs, :study_reminder_id
    remove_column :study_logs, :study_reminder_id, :integer
    remove_column :study_logs, :total_study_time, :integer

    drop_table :study_reminders do |t|
      t.datetime :start_time
      t.datetime :end_time
      t.references :user, null: false, foreign_key: true
      t.timestamps
      t.string :title
    end
  end
end
