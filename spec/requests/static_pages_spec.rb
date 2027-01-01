require 'rails_helper'

RSpec.describe "規約の画面", type: :request do
  it "個人が運営する無料のサービスとして書かれている" do
    [ terms_path, privacy_path ].each do |path|
      get path
      expect(response).to have_http_status(:ok)
      expect(response.body).to include("個人が開発・運営しているサービス")
      expect(response.body).not_to match(/当社|有償|購買|買収/)
    end
  end
end
