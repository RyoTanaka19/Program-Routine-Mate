# app/models/study_genre.rb
class StudyGenre < ApplicationRecord
  GENRES = {
    "Ruby" => "Ruby",
    "Ruby on Rails" => "Ruby_on_Rails",
    "SQL" => "SQL",
    "PHP" => "PHP_(プログラミング言語)",
    "Laravel" => "Laravel",
    "ITパスポート試験" => "ITパスポート試験",
    "基本情報技術者試験" => "基本情報技術者試験",
    "アルゴリズム" => "アルゴリズム",
    "Web技術" => "WEB",
    "Java" => "Java",
    "Spring" => "Spring_Framework",
    "データベース設計" => "データベース設計",
    "Git" => "Git",
    "Docker" => "Docker",
    "AWS" => "Amazon_Web_Services",
    "JavaScript" => "JavaScript",
    "React" => "React",
    "TypeScript" => "TypeScript",
    "Next.js" => "Next.js",
    "Python" => "Python",
    "Django" => "Django",
    "HTML" => "HyperText_Markup_Language",
    "CSS" => "Cascading Style Sheets"
  }.freeze

  # 新しくは選べないジャンル（前に記録した人の画面に、同じ名前で出すため）
  RETIRED_GENRES = {
    "Go" => "Go (プログラミング言語)", "CakePHP" => "CakePHP",
    "Swift" => "Swift (プログラミング言語)", "Kotlin" => "Kotlin", "Flutter" => "Flutter",
    "C言語" => "C言語", "C++" => "C%2B%2B", "C#" => "C_sharp", "VBA" => "Visual_Basic_for_Applications",
    "応用情報技術者試験" => "応用情報技術者試験"
  }.freeze

  def self.ransackable_attributes(auth_object = nil)
    [ "name" ]
  end

  belongs_to :user
  has_many :study_logs, dependent: :destroy
  has_many :user_study_genres, dependent: :destroy
  has_many :user_study_badges, dependent: :destroy

  validates :name, presence: true,
                   uniqueness: { scope: :user_id, message: "はすでに登録されています。" },
                   inclusion: { in: GENRES.values }

  REQUIRED_DAYS = 21 # 次のジャンルに進むために必要な、記録した日数

  # 21日分の記録を達成したか
  def achieved?
    continuous_days >= REQUIRED_DAYS
  end

  # 記録した日数（休んでも減らない）
  def continuous_days
    study_logs.select(:date).distinct.count
  end

  # 選択を取り消す。記録やバッジがあれば残す
  def cancel!
    study_logs.exists? || user_study_badges.exists? ? update_column(:canceled_at, Time.current) : destroy!
  end

  # 取り消したジャンルを、もう一度選ぶ（日数は続きから）
  def resume!
    update_columns(canceled_at: nil, created_at: Time.current)
  end

  # 表示名を取得
  def display_name
    GENRES.key(name) || RETIRED_GENRES.key(name) || name
  end
end
