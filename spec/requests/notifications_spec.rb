require 'rails_helper'

RSpec.describe "通知", type: :request do
  let(:owner) { create(:user, name: "花子") }
  let(:friend) { create(:user, name: "太郎") }
  let(:study_log) { create(:study_log, user: owner, content: "配列") }

  def comment(text = "すごい")
    StudyComment.create!(user: friend, study_log: study_log, text: text)
  end

  def page
    Nokogiri::HTML(response.body)
  end

  # 投稿すると届くバッジの通知は、数えないようにしておく
  before do
    study_log
    Notification.delete_all
  end

  it "ログインしていなければ、ログイン画面へ移る" do
    get notifications_path
    expect(response).to redirect_to(new_user_session_path)
  end

  context "投稿した人がログインしているとき" do
    before { sign_in owner }

    it "届いたときに画面を開いていなくても、あとから見られる" do
      comment("分かりやすい")
      StudyLike.create!(user: friend, study_log: study_log)

      get notifications_path
      messages = page.css("[data-notification]").map(&:text)
      expect(messages.first).to include("太郎さんがあなたの学習記録「配列」にいいねしました！")
      expect(messages.last).to include("太郎さんがあなたの学習記録「配列」にコメントしました！", "分かりやすい", "たった今")
    end

    it "届いてからの時間を出す" do
      comment.notification.update!(created_at: 3.hours.ago)
      get notifications_path
      expect(page.at_css("[data-notification] time").text).to eq("約3時間前")
    end

    it "ベルには、まだ読んでいない数と、新しい5件を出す" do
      6.times { |i| comment("コメント#{i}") }
      get study_logs_path
      expect(page.at_css("#notification-count").text).to include("6", "未読6件")

      get latest_notifications_path
      expect(response.media_type).to eq("text/vnd.turbo-stream.html")
      expect(response.body.scan("data-notification=").size).to eq(5)
      expect(response.body).not_to include("コメント0")
    end

    it "読んでいないものがなければ、赤い丸を出さない" do
      get study_logs_path
      expect(page.at_css("#notification-count").text.strip).to be_empty
    end

    it "100件以上は、99+と出す" do
      100.times { comment }
      get study_logs_path
      expect(page.at_css("#notification-count").text).to include("99+")
    end

    it "押すと、読んだことにして、そのコメントの場所を開く" do
      comment
      notification = owner.notifications.first
      patch notification_path(notification)
      anchor = "study_comment_#{notification.source_id}"
      expect(response).to redirect_to(study_log_path(study_log, anchor: anchor))
      follow_redirect!
      expect(page.at_css("##{anchor}")).to be_present
      expect(notification.reload).to be_read
    end

    it "種類ごとに絵を付け、いいねは投稿を開く" do
      comment
      like = StudyLike.create!(user: friend, study_log: study_log)
      get notifications_path
      expect(page.title).to eq("通知 | ProgramRoutineMate")
      expect(page.css("main [data-icon]").map { |icon| icon["data-icon"] }).to include("StudyComment", "StudyLike")
      patch notification_path(like.notification)
      expect(response).to redirect_to(study_log_path(study_log))
    end

    it "長い題名は、15文字と「…」に縮める（16文字なら、同じ長さなのでそのまま出す）" do
      study_log.update!(content: "あ" * 17)
      comment
      expect(owner.notifications.first.message).to include("「#{'あ' * 15}…」")
      study_log.update!(content: "あ" * 16)
      expect(owner.notifications.reload.first.message).to include("「#{'あ' * 16}」")
    end

    it "ないページを開いたときは、最後のページを出す" do
      11.times { comment }
      get notifications_path(page: 99)
      expect(page.css("main [data-notification]").size).to eq(1)
      owner.notifications.delete_all
      get notifications_path(page: 99)
      expect(page.at_css("main").text).to include("通知はありません")
    end

    it "通知がないときは、投稿一覧へ案内する" do
      owner.notifications.delete_all
      get notifications_path
      expect(page.at_css("main a[href='#{study_logs_path}']").text).to include("投稿一覧を見る")
    end

    it "バッジの通知を押すと、バッジの画面を開く" do
      badge = StudyBadge.create!(name: "初めての記録", description: "説明", icon: "")
      UserStudyBadge.where(user: owner).delete_all
      earned = owner.user_study_badges.create!(study_badge: badge, earned_at: Time.current)
      get notifications_path
      expect(page.text).to include("「初めての記録」スタンプを獲得しました！")
      patch notification_path(earned.notification)
      expect(response).to redirect_to(study_badges_path)
    end

    it "すべて既読にできる。ほかの人の通知は変わらない" do
      2.times { comment }
      others = create(:study_log, user: friend)
      StudyComment.create!(user: owner, study_log: others, text: "いいね")

      patch read_all_notifications_path
      expect(owner.notifications.unread).to be_empty
      expect(friend.notifications.unread).to be_present
    end

    it "ほかの人の通知や、消えた通知は開けない" do
      others = create(:study_log, user: friend)
      theirs = StudyComment.create!(user: owner, study_log: others, text: "いいね").notification
      [ theirs.id, 0 ].each do |id|
        patch notification_path(id)
        expect(response).to redirect_to(notifications_path)
      end
      expect(theirs.reload).not_to be_read
    end

    it "数が増えても、問い合わせの数は増えない" do
      count = lambda do
        queries = 0
        counter = ->(*, payload) { queries += 1 unless payload[:name] == "SCHEMA" }
        ActiveSupport::Notifications.subscribed(counter, "sql.active_record") { get notifications_path }
        queries
      end
      comment
      count.call
      one = count.call
      5.times { StudyComment.create!(user: create(:user), study_log: study_log, text: "すごい") }
      expect(count.call).to be <= one
    end
  end

  it "自分へのコメントやいいねは、通知しない" do
    StudyComment.create!(user: owner, study_log: study_log, text: "メモ")
    StudyLike.create!(user: owner, study_log: study_log)
    expect(Notification.count).to eq(0)
  end

  it "コメントやいいねが消えたら、通知も消える" do
    comment.destroy!
    StudyLike.create!(user: friend, study_log: study_log).destroy!
    expect(Notification.count).to eq(0)
  end

  it "投稿した人やコメントした人が退会しても、通知は残らない" do
    comment
    friend.destroy!
    expect(Notification.count).to eq(0)

    StudyComment.create!(user: create(:user), study_log: study_log, text: "すごい")
    owner.destroy!
    expect(Notification.count).to eq(0)
  end

  it "すぐに届ける仕組みが止まっていても、コメントと通知は残る" do
    allow(NotificationJob).to receive(:perform_later).and_raise("Redisにつながらない")
    expect { comment }.to change(StudyComment, :count).by(1).and change(Notification, :count).by(1)
  end
end
