require 'rails_helper'

RSpec.describe "案内の画面", type: :request do
  it "個人が運営する無料のサービスとして書かれている" do
    [ terms_path, privacy_path ].each do |path|
      get path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("個人が開発・運営しているサービス")
      expect(response.body).not_to match(/当社|有償|購買|買収/)
    end
  end

  describe "トップ画面" do
    let(:links) { get root_path; Nokogiri::HTML(response.body).css("main a").map { |a| a["href"] } }

    it "ログイン前は、新規登録へ案内する" do
      expect(links).to eq([ new_user_registration_path ])
      expect(response.body).to include("使い方は、3つだけ")
    end

    it "ログイン中は、よく使う4つの画面へ案内する" do
      sign_in create(:user)
      expect(links).to eq([ study_logs_path, study_reminders_path, new_study_genre_path, new_study_log_path ])
    end
  end
end
