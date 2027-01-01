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

  def default_meta_tags
    {
      site: "ProgramRoutineMate",
      title: "プログラミング学習を共有するアプリです",
      reverse: true,
      charset: "utf-8",
      description: "初学者がプログラミング学習を継続し、他の学習者と共有するアプリです。",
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
