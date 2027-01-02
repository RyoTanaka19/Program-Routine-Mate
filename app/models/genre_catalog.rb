# ジャンルを選ぶ画面に並べる内容（目的ごとの分け方、一言の説明、今週学習している人数）
class GenreCatalog
  # 目的 => { 画面に出す名前 => 一言の説明 }（名前は StudyGenre::GENRES と合わせる）
  GROUPS = {
    "Webサービスを作りたい" => {
      "HTML" => "Webページの見出しや文章を作る言語",
      "CSS" => "Webページの色や配置を整える言語",
      "JavaScript" => "Webページに動きを付ける言語",
      "Ruby" => "読みやすく、Webサービス作りによく使われる言語",
      "PHP" => "多くのWebサイトで使われている言語",
      "Python" => "短く書けて、AIやデータ分析によく使われる言語",
      "Ruby on Rails" => "RubyでWebサービスを作るための道具",
      "Laravel" => "PHPでWebサービスを作るための道具",
      "Django" => "PythonでWebサービスを作るための道具",
      "TypeScript" => "JavaScriptに、間違いを見つけやすくする仕組みを足した言語",
      "React" => "画面を部品に分けて作るための道具",
      "Next.js" => "Reactを使って、Webサービス全体を作るための道具",
      "Java" => "会社の大きなシステムによく使われる言語",
      "Spring" => "JavaでWebサービスを作るための道具（Spring Bootを含む）"
    },
    "開発の土台を身につけたい" => {
      "Git" => "変更の記録を残し、チームで開発するための道具",
      "SQL" => "データを取り出したり、保存したりする言語",
      "データベース設計" => "データを整理して保存するための考え方",
      "アルゴリズム" => "問題を解く手順の考え方",
      "Web技術" => "Webページが手元に届くまでの仕組み",
      "Docker" => "どのパソコンでも、同じ環境で動かすための道具",
      "AWS" => "サービスを公開するときに使う、Amazonの仕組み"
    },
    "資格を取りたい" => {
      "ITパスポート試験" => "ITの基本を広く学ぶ、最初の国家試験",
      "基本情報技術者試験" => "エンジニアの基本を問う国家試験"
    }
  }.freeze

  # 初学者におすすめの目印を付けるジャンル（迷わないように、ほかより先に並べる）
  FOR_BEGINNERS = [ "HTML", "CSS", "JavaScript", "Ruby", "PHP", "Python" ].freeze

  Item = Struct.new(:label, :name, :description, :people, :posts, :status, keyword_init: true) do
    def for_beginners? = FOR_BEGINNERS.include?(label)
  end

  # そのジャンルの、一言の説明
  def self.description(label)
    GROUPS.values.reduce(:merge)[label]
  end

  def initialize(user = nil)
    @user = user
  end

  # [ [ 目的, [ Item, ... ] ], ... ]
  def groups
    GROUPS.map do |title, genres|
      [ title, genres.map { |label, description| item(label, description) } ]
    end
  end

  private

  def item(label, description)
    name = StudyGenre::GENRES.fetch(label)
    Item.new(label: label, name: name, description: description,
             people: people[name].to_i, posts: posts[name].to_i, status: statuses[name])
  end

  # 今週（月曜日から）記録した人数。やめた人は含めない
  def people
    @people ||= logs.this_week.distinct.count(:user_id)
  end

  def posts
    @posts ||= logs.count
  end

  def logs
    StudyLog.joins(:study_genre).group("study_genres.name")
  end

  # 自分が使ったことのあるジャンルは、選び直せないので印を付ける（取り消したものは、次を選べるときに選び直せる）
  def statuses
    return {} unless @user

    @statuses ||= begin
      current = @user.current_genre
      can_choose = current.nil? || current.achieved?
      @user.study_genres.to_h { |genre| [ genre.name, status(genre, current, can_choose) ] }
    end
  end

  def status(genre, current, can_choose)
    return :current if genre == current
    return :achieved if genre.achieved?

    :used unless genre.canceled_at && can_choose
  end
end
