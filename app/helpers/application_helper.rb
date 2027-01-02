module ApplicationHelper
  def flash_background_color(type)
    case type.to_sym
    when :notice then "bg-green-500"
    when :alert  then "bg-red-500"
    end
  end

  # プロフィール画像（決めていない人は、人の形の絵）
  def user_icon(user)
    user&.profile_image? ? user.profile_image.url : "default_user_icon.svg"
  end

  # 「|」で区切った文を、言葉の途中で改行しないように出す
  def phrases(text)
    safe_join(text.split("|").map { |phrase| tag.span(phrase, class: "inline-block") })
  end

  def default_meta_tags
    {
      site: "ProgramRoutineMate",
      title: "21日間、1つのジャンルを学び続ける",
      reverse: true,
      charset: "utf-8",
      description: "プログラミングの学習を、毎日少しずつ記録するサービスです。休んでも、進んだ日数は減りません。",
      keywords: "プログラミング, 学習, 継続, 初学者",
      canonical: "https://program-routine-mate.com",
      separator: "|",
      og: {
        site_name: :site,
        title: :title,
        description: :description,
        type: "website",
        url: "https://program-routine-mate.com",
        image: image_url("mate.png"),
        locale: "ja_JP"
      },
      twitter: {
        card: "summary_large_image",
        site: "@58a_tanaka_ryo",
        image: image_url("mate.png")
      }
    }
  end
end
