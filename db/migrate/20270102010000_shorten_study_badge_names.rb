# バッジの名前を短くする（もらったバッジは名前で探すので、保存した名前も一緒に変える）
class ShortenStudyBadgeNames < ActiveRecord::Migration[8.1]
  NAMES = {
    "初めての学習記録達成!" => "はじめの一歩",
    "2日学習記録達成!" => "2日達成",
    "3日学習記録達成!" => "3日達成",
    "5日学習記録達成!" => "5日達成",
    "7日学習記録達成!" => "7日達成",
    "14日学習記録達成!" => "14日達成",
    "21日学習記録達成!" => "21日達成"
  }.freeze

  def up
    NAMES.each { |old, new| rename(old, new) }
  end

  def down
    NAMES.each { |old, new| rename(new, old) }
  end

  private

  def rename(from, to)
    execute "UPDATE study_badges SET name = #{connection.quote(to)} WHERE name = #{connection.quote(from)}"
  end
end
