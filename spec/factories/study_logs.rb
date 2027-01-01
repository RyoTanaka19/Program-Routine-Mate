FactoryBot.define do
  factory :study_log do
    association :user
    study_genre { association(:study_genre, user: user) }
    content { "勉強した内容" }
    text { "詳細な内容" }
    date { Time.zone.today }

    # study_reminder は任意（optional）
    study_reminder { nil }
  end
end
