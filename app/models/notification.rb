# 1人の利用者に届いた通知
class Notification < ApplicationRecord
  LATEST = 5 # ベルに出す数

  # 文を作るときに使うデータ（まとめて読み込む）
  SOURCES = {
    "StudyComment" => [ :user, :study_log ],
    "StudyLike" => [ :user, :study_log ],
    "UserStudyBadge" => [ :study_badge, :study_genre ]
  }.freeze

  belongs_to :user
  belongs_to :source, polymorphic: true

  scope :newest, -> { order(created_at: :desc, id: :desc) }
  scope :unread, -> { where(read_at: nil) }

  def self.with_sources(scope)
    notifications = scope.preload(:source).load
    notifications.group_by(&:source_type).each do |type, group|
      ActiveRecord::Associations::Preloader.new(records: group.filter_map(&:source), associations: SOURCES.fetch(type)).call
    end
    notifications
  end

  def read?
    read_at.present?
  end

  def read!
    update!(read_at: Time.current) unless read?
  end

  def badge?
    source_type == "UserStudyBadge"
  end

  def comment?
    source_type == "StudyComment"
  end

  def message
    if badge?
      text = I18n.t("notifications.messages.badge", name: source.study_badge.name, kind: source.study_badge.kind)
      return source.study_genre ? I18n.t("notifications.messages.in_genre", genre: source.study_genre.display_name, text: text) : text
    end

    key = comment? ? :comment : :like
    I18n.t("notifications.messages.#{key}", name: source.user.name, content: source.study_log.content.truncate(16, omission: "…"))
  end

  # コメントの中身
  def detail
    source.text.truncate(60) if comment?
  end
end
