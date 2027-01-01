class CreateNotifications < ActiveRecord::Migration[8.1]
  def change
    create_table :notifications do |t|
      t.references :user, null: false, foreign_key: true, index: false # 受け取る人
      t.references :source, null: false, polymorphic: true, index: { unique: true } # 通知のもと（コメント・いいね・バッジ）
      t.datetime :read_at
      t.timestamps
    end
    add_index :notifications, [ :user_id, :created_at ]
  end
end
