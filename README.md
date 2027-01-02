![ProgramRoutineMate](app/assets/images/ogp.png)

## ▪️ サービス概要

ProgramRoutineMateは、**21日間、1つのジャンルを学び続ける**ための、プログラミング初学者向けの学習記録サービスです。
学んだことを記録すると、21個のマスが1つずつ埋まり、AIがその記録から練習問題を作ります。
休んでも、埋まったマスは減りません。

現在は、公開の準備中です。

## ▪️ このサービスへの思い・作りたい理由

私は未経験から約2年間、IT業界でシステムエンジニアとして働いていました。
当時は、業務に必要なスキルを身につけるため、一人で黙々とプログラミング学習をしていました。

その後、退職してプログラミングスクール「RUNTEQ」に入学しました。
RUNTEQではコミュニティが非常に活発で、MattermostやDiscordを通じて他の受講生の学習記録や努力を共有し合うことができます。
この環境で学習するうちに、一人で学んでいた頃よりも大きくモチベーションが高まり、今でも楽しく学習を継続できています。

この経験から、「コミュニティの力で学習は加速し、継続しやすくなる」と強く実感しました。
卒業後も同じような環境で学習を続けたい、さらにRUNTEQ生以外の人ともつながりたいという思いから、このサービスの開発を始めました。

## ▪️ 解決したいこと

| 初学者の悩み | このサービスでの工夫 |
| --- | --- |
| 何から学べばよいか分からない | 目的ごとにジャンルをまとめ、「初学者におすすめ」の印を付けた |
| 手を広げすぎて、続かない | 一度に取り組むジャンルを1つにしぼり、21日分で次に進む |
| 1日休むと、やめてしまう | 連続した日数ではなく、**記録した日数**を数える。休んでも減らない |
| 学んだつもりで、身についていない | 自分の記録からAIが問題を作り、数日後に復習の問題も出す |
| 一人では、やる気が続かない | ほかの人の記録を見て、いいねやコメントを送り合える |

## ▪️ 機能紹介

| ジャンルを選ぶ | 学んだことを記録する |
| --- | --- |
| ![ジャンルを選ぶ画面](app/assets/images/usage/genres.png) | ![記録を書く画面](app/assets/images/usage/record.png) |
| 23のジャンルから1つを選びます。途中で変えても、それまでの記録は残ります。 | 学習内容・学んだこと・画像を記録します。書いている間にログインが切れても、入力した内容は元に戻ります。 |

| AIの問題に挑戦する | 21日チャレンジ |
| --- | --- |
| ![採点結果の画面](app/assets/images/usage/quiz.png) | ![21日チャレンジの画面](app/assets/images/usage/challenge.png) |
| 記録をもとに、Claudeが4択の問題と解説を作ります。間違えたら、もう一度解けます。 | 記録した日数だけマスが埋まります。埋まったマスから、その日の記録を見られます。 |

| 学習カレンダー | スタンプとバッジ |
| --- | --- |
| ![学習カレンダーの画面](app/assets/images/usage/calendar.png) | ![スタンプとバッジの画面](app/assets/images/usage/badges.png) |
| 学習した日とジャンルを、月ごとに見られます。 | 日数に応じてスタンプがたまり、21日でジャンルごとのバッジがもらえます。 |

| 投稿一覧 | |
| --- | --- |
| ![投稿一覧の画面](app/assets/images/usage/posts.png) | ほかの人の記録を、ジャンルやキーワードで探せます。いいねやコメントが届くと、画面を読み直さなくてもベルの数字が増えます。 |

## ▪️ 工夫したところ

### 続けやすさを優先して、機能を減らした
以前は、ランキング、学習時間の記録、Wikipediaの説明、グラフなどもありました。
「21日間、1つのジャンルを学び続ける」という目的に合うかを1つずつ見直し、必要なものだけを残しました。

### AIの問題の質と安全
- 問題・正解・解説を**1回でまとめて**作り、正解と解説が食い違わないようにした
- 正解の場所がかたよらないよう、選択肢はアプリ側で混ぜる
- AIに送るのは学習の記録だけで、名前やメールアドレスは送らない
- 使いすぎを防ぐため、1人1日3回までにした。作れなかったときは、回数を減らさない

### 動かす費用と手間を減らした
通知のために使っていたRedisとSidekiqをやめ、ActionCableだけで届けるようにしました。

### 直しても壊れないようにした
RSpecのテストを約300件用意し、変更のたびに、GitHub Actionsでテスト・RuboCop・Brakeman（安全の検査）を動かしています。

## ▪️ 使用技術

| カテゴリ | 技術 |
| --- | --- |
| バックエンド | Ruby 3.4 / Ruby on Rails 8.1 |
| フロントエンド | Hotwire（Turbo・Stimulus）/ Tailwind CSS |
| データベース | PostgreSQL |
| AI | Claude API（Claude Sonnet 5.6） |
| 認証 | Devise / Googleログイン |
| リアルタイム通信 | ActionCable |
| 画像の保存 | CarrierWave / Amazon S3 |
| メール | Resend |
| テスト・検査 | RSpec / RuboCop / Brakeman |
| CI | GitHub Actions |
| 開発環境 | Docker |

## ▪️ ER図

```mermaid
erDiagram
    users ||--o{ study_genres : "選ぶ"
    users ||--o{ study_logs : "記録する"
    study_genres ||--o{ study_logs : "分ける"
    study_logs ||--o{ study_challenges : "AIの問題"
    study_challenges ||--o{ study_answers : "回答"
    users ||--o{ study_answers : "答える"
    study_logs ||--o{ study_comments : "コメント"
    users ||--o{ study_comments : "書く"
    study_logs ||--o{ study_likes : "いいね"
    users ||--o{ study_likes : "付ける"
    users ||--o{ notifications : "受け取る"
    users ||--o{ user_study_badges : "もらう"
    study_badges ||--o{ user_study_badges : "種類"
    study_genres ||--o{ user_study_badges : "ジャンル"

    users {
        string email
        string name
        string profile_image
        integer ai_questions_count
    }
    study_genres {
        bigint user_id FK
        string name
        datetime canceled_at
    }
    study_logs {
        bigint user_id FK
        bigint study_genre_id FK
        string content
        text text
        string image
        date date
    }
    study_challenges {
        bigint study_log_id FK
        text user_response
        text explanation
        boolean review
    }
    study_answers {
        bigint study_challenge_id FK
        bigint user_id FK
        string user_answer
        string correct_answer
    }
    study_comments {
        bigint study_log_id FK
        bigint user_id FK
        text text
    }
    study_likes {
        bigint study_log_id FK
        bigint user_id FK
    }
    notifications {
        bigint user_id FK
        string source_type
        bigint source_id
        datetime read_at
    }
    study_badges {
        string name
    }
    user_study_badges {
        bigint user_id FK
        bigint study_badge_id FK
        bigint study_genre_id FK
        datetime earned_at
    }
```

## ▪️ 画面遷移図

[Figma](https://www.figma.com/design/l76ZQiTKnKvVSaeN2Gx7GI/Program-Routin-Mate-%E7%94%BB%E9%9D%A2%E9%81%B7%E7%A7%BB%E5%9B%B3?node-id=0-1&p=f&t=WXJwUnWwraNNPRDn-0)（開発を始めたころの設計です）

## ▪️ 今後の開発について
GitHubと連携し、このWebアプリからリポジトリを作成できるようにしたり、
学習記録に応じて個人のGitHubの「草（貢献グラフの緑）」が増えるような機能の実装に挑戦したいと考えています。

また、ユーザーの意見を参考にしながら、開発やUI・UXのブラッシュアップも進めていきたいと思っています。
