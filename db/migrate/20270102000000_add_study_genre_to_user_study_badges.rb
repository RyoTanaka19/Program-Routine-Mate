# バッジを、ジャンルごとにもらえるようにする
class AddStudyGenreToUserStudyBadges < ActiveRecord::Migration[8.1]
  def up
    add_reference :user_study_badges, :study_genre, foreign_key: true
    remove_index :user_study_badges, [ :user_id, :study_badge_id ]

    # これまでのバッジは、いちばん長く続けたジャンルのものにする（記録がなければ、最後に決めたジャンル）
    execute <<~SQL
      UPDATE user_study_badges SET study_genre_id = (
        SELECT study_genres.id FROM study_genres
        LEFT JOIN study_logs ON study_logs.study_genre_id = study_genres.id
        WHERE study_genres.user_id = user_study_badges.user_id
        GROUP BY study_genres.id
        ORDER BY COUNT(DISTINCT study_logs.date) DESC, study_genres.created_at DESC, study_genres.id DESC
        LIMIT 1
      )
    SQL

    add_index :user_study_badges, [ :user_id, :study_badge_id, :study_genre_id ], unique: true, name: "index_user_study_badges_on_user_badge_and_genre"
  end

  # 2つ目以降のジャンルでもらったバッジは、元の形では持てないので、最初の1つだけを残す
  def down
    execute <<~SQL
      DELETE FROM notifications WHERE source_type = 'UserStudyBadge' AND source_id NOT IN (SELECT MIN(id) FROM user_study_badges GROUP BY user_id, study_badge_id)
    SQL
    execute <<~SQL
      DELETE FROM user_study_badges WHERE id NOT IN (SELECT MIN(id) FROM user_study_badges GROUP BY user_id, study_badge_id)
    SQL
    remove_index :user_study_badges, name: "index_user_study_badges_on_user_badge_and_genre"
    remove_reference :user_study_badges, :study_genre, foreign_key: true
    add_index :user_study_badges, [ :user_id, :study_badge_id ], unique: true
  end
end
