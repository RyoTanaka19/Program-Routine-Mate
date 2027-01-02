# ジャンルの選択を取り消した日時（記録とバッジは残すため、ジャンルは消さない）
class AddCanceledAtToStudyGenres < ActiveRecord::Migration[8.1]
  def change
    add_column :study_genres, :canceled_at, :datetime
  end
end
