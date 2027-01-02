# 21日達成のバッジに入れる、ジャンルごとの絵（すべて自作。公式のロゴは使わない）
class GenreBadge
  # 画面に出す名前 => 絵のファイル名
  IMAGES = {
    "HTML" => "html", "CSS" => "css", "JavaScript" => "javascript", "Ruby" => "ruby",
    "Python" => "python", "Ruby on Rails" => "rails", "PHP" => "php", "Laravel" => "laravel",
    "Django" => "django", "TypeScript" => "typescript", "React" => "react", "Next.js" => "nextjs",
    "Java" => "java", "Spring" => "spring", "Git" => "git", "SQL" => "sql",
    "データベース設計" => "database", "アルゴリズム" => "algorithm", "Web技術" => "web", "Docker" => "docker",
    "AWS" => "aws", "ITパスポート試験" => "it_passport", "基本情報技術者試験" => "fundamental"
  }.freeze

  # 絵の場所。選べなくしたジャンルなど、絵がないときは nil
  def self.image(label)
    IMAGES[label]&.then { |name| "genre_badges/#{name}.svg" }
  end
end
