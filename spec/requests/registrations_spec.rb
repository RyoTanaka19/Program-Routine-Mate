require 'rails_helper'

RSpec.describe "メールアドレスでの登録", type: :request do
  def sign_up(email, **changes)
    post user_registration_path, params: {
      user: { name: "利用者", email: email, password: "password123", password_confirmation: "password123", terms_agreed: "1" }.merge(changes).compact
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
    expect(response).to have_http_status(:unprocessable_content)
  end

  it "規約に同意しなければ登録できない" do
    [ "0", nil ].each do |agreed|
      expect { sign_up("new@example.com", terms_agreed: agreed) }.not_to change(User, :count)
      expect(response.body).to include("利用規約とプライバシーポリシーに同意してください")
    end
  end

  it "短いパスワードでは登録できない" do
    expect { sign_up("new@example.com", password: "a", password_confirmation: "a") }.not_to change(User, :count)
    expect(response.body).to include("パスワードは8文字以上で入力してください")
  end

  it "間違いが複数あるときは、上にまとめてすべて知らせる" do
    create(:user, email: "same@example.com")
    sign_up("same@example.com", name: "", password: "a", password_confirmation: "b")

    form = Nokogiri::HTML(response.body).at_css("form#new_user")
    expect(form.css("[role=alert]").size).to eq(1)
    expect(form.css("[role=alert] li").map { |li| li.text.strip }).to contain_exactly(
      "メールアドレスはすでに存在します", "ユーザー名を入力してください",
      "パスワードは8文字以上で入力してください", "パスワード（確認用）が一致しません"
    )
  end

  it "登録できなかったことを通知し、次の画面には残さない" do
    sign_up("new@example.com", name: "")
    expect(toast).to eq("新規登録できませんでした。")
    get new_user_registration_path
    expect(toast).to be_nil
  end

  it "ログインできなかったことを通知し、理由は入力欄の上に出す" do
    post user_session_path, params: { user: { email: "nobody@example.com", password: "password123" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(toast).to eq("ログインできませんでした。")
    expect(Nokogiri::HTML(response.body).at_css("main [role=alert]").text.strip).to eq("メールアドレスまたはパスワードが違います。")
  end

  it "ログインが必要な画面を開いたときは、通知だけで知らせる" do
    get study_badges_path
    follow_redirect!
    expect(toast).to eq("ログインしてください。")
    expect(Nokogiri::HTML(response.body).at_css("main [role=alert]")).to be_nil
  end

  it "ほかの画面ですでにログアウトしていても、日本語で知らせる" do
    delete destroy_user_session_path
    follow_redirect!
    expect(toast).to eq("すでにログアウトしています。")
  end

  def toast
    Nokogiri::HTML(response.body).at_css("#flash-message-0 span")&.text&.strip
  end
end
