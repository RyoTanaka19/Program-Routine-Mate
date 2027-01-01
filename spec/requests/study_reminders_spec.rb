require 'rails_helper'

RSpec.describe "StudyReminders", type: :request do
  let(:user) { create(:user) }

  before do
    sign_in user
  end

  describe "GET /study_reminders" do
    it "自分の予定が表示される" do
      create(:study_reminder, user: user, title: "朝の学習")

      get study_reminders_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("朝の学習")
    end
  end

  describe "GET /study_reminders/new" do
    context "dateパラメータがある場合" do
      it "指定日のstart_timeとend_timeが設定される" do
        get new_study_reminder_path(date: "2025-07-11")

        expect(response).to have_http_status(:ok)
        expect(response.body.scan("2025-07-11T00:00").size).to eq(2)
      end
    end

    context "dateパラメータがない場合" do
      it "start_timeがnilであること" do
        get new_study_reminder_path

        expect(response).to have_http_status(:ok)
        expect(response.body).not_to match(/value="\d{4}-\d{2}-\d{2}T/)
      end
    end
  end

  describe "POST /study_reminders" do
    context "有効なパラメータの場合" do
      it "リマインダーが作成される" do
        valid_params = {
          study_reminder: {
            title: "勉強時間",
            start_time: 1.hour.from_now,
            end_time: 2.hours.from_now
          }
        }

        expect {
          post study_reminders_path, params: valid_params
        }.to change(user.study_reminders, :count).by(1)

        expect(response).to redirect_to(study_reminders_path)
        follow_redirect!
        expect(response.body).to include("学習開始時間と学習終了時間が設定されました")
      end
    end

    context "無効なパラメータの場合（end_timeが空）" do
      it "バリデーションエラーが表示され、formが再描画される" do
        invalid_params = {
          study_reminder: {
            title: "失敗テスト",
            start_time: Time.zone.now,
            end_time: nil
          }
        }

        post study_reminders_path, params: invalid_params

        expect(response).to have_http_status(:unprocessable_content)
        expect(response.body).to include("study-reminder-form") # turbo_streamで置換される要素
      end
    end
  end
end
