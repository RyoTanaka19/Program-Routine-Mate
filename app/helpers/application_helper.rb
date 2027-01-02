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

  # ヘッダーで、今いる場所として下線を付けるもの
  def header_section
    case controller_path
    when "study_logs" then action_name.in?(%w[new create]) ? :post : :posts
    when "calendars" then :calendar
    when "study_genres" then :genre
    when "notifications" then :notifications
    when "study_badges" then :menu
    when "study_answers" then :menu if action_name == "history"
    when "users" then :menu if @user == current_user
    when "static_pages" then :guide if action_name == "usage"
    end
  end

  def header_label(text, current)
    tag.span(text, class: "mt-1 text-[10px] leading-4 md:text-xs whitespace-nowrap border-b-2 #{current ? 'border-white font-bold' : 'border-transparent'}")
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
