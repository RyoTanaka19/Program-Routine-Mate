require 'rails_helper'

RSpec.describe "メールアドレスでの登録", type: :request do
  def sign_up(email)
    post user_registration_path, params: {
      user: { name: "利用者", email: email, password: "password123", password_confirmation: "password123" }
    }
  end

  it "何人でも登録できる" do
    3.times do |i|
      expect { sign_up("user#{i}@example.com") }.to change(User, :count).by(1)
      expect(response).to redirect_to(study_logs_path)
      delete destroy_user_session_path
    end
  end

  it "同じメールアドレスでは登録できない" do
    create(:user, email: "same@example.com")
    expect { sign_up("same@example.com") }.not_to change(User, :count)
    expect(response).to have_http_status(:unprocessable_entity)
  end
end
