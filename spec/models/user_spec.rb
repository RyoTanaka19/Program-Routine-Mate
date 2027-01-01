require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'バリデーション' do
    it '有効なユーザーであること' do
      user = build(:user)
      expect(user).to be_valid
    end

    it '名前がないと無効' do
      user = build(:user, name: nil)
      expect(user).to_not be_valid
      expect(user.errors[:name]).to include("を入力してください")
    end

    it 'メールアドレスがないと無効' do
      user = build(:user, email: nil)
      expect(user).to_not be_valid
    end

    it '同じメールアドレスは登録できない（大文字小文字無視）' do
      create(:user, email: "test@example.com")
      user = build(:user, email: "TEST@example.com")
      expect(user).to_not be_valid
      expect(user.errors[:email]).to include("はすでに存在します")
    end

    it 'パスワードがないと無効（通常登録時）' do
      user = build(:user, password: nil, password_confirmation: nil)
      expect(user).to_not be_valid
      expect(user.errors[:password]).to include("を入力してください")
    end

it 'パスワードと確認が一致しないと無効' do
  user = build(:user, password: "password123", password_confirmation: "wrong")
  expect(user).to_not be_valid
  # 部分一致でメッセージをチェックする方法
  expect(user.errors[:password_confirmation].join).to include("一致しません")
end
  end

  it "uidが空の人は、何人でも登録できる" do
    create(:user, provider: nil, uid: nil)
    expect(build(:user, provider: nil, uid: nil)).to be_valid
  end

  it "同じサービスの同じuidでは、1人しか登録できない" do
    create(:user, provider: "line", uid: "1")
    expect(build(:user, provider: "line", uid: "1")).not_to be_valid
    expect(build(:user, provider: "github", uid: "1")).to be_valid
  end

  describe '.from_omniauth' do
    let(:auth_info) do
      OmniAuth::AuthHash.new({
        provider: "github",
        uid: "123456",
        info: {
          name: "GitHub User",
          email: "github@example.com"
        }
      })
    end

    it "既存ユーザーがproviderとuidで見つかる場合、そのユーザーを返す" do
      existing_user = create(:user, provider: "github", uid: "123456")
      expect(User.from_omniauth(auth_info)).to eq existing_user
    end

    it "メールが一致するユーザーがいればproviderとuidを更新して返す" do
      existing_user = create(:user, email: "github@example.com", provider: nil, uid: nil)
      updated_user = User.from_omniauth(auth_info)
      expect(updated_user).to eq existing_user
      expect(updated_user.provider).to eq "github"
      expect(updated_user.uid).to eq "123456"
    end

    it "つないだあとは、前のパスワードとログイン中の状態が使えなくなる" do
      existing_user = create(:user, email: "github@example.com", provider: nil, uid: nil, password: "password123")
      session = User.serialize_into_session(existing_user)
      User.from_omniauth(auth_info)

      expect(existing_user.reload.valid_password?("password123")).to be false
      expect(User.serialize_from_session(*session)).to be_nil
    end

    it "すでに別のサービスで登録した人の情報は変えない" do
      existing_user = create(:user, email: "github@example.com", provider: "google_oauth2", uid: "999", password: "password123")

      expect(User.from_omniauth(auth_info)).to eq existing_user
      expect(existing_user.reload).to have_attributes(provider: "google_oauth2", uid: "999")
      expect(existing_user.valid_password?("password123")).to be true
    end

    it "新規ユーザーを作成して返す" do
      user = User.from_omniauth(auth_info)
      expect(user).to be_persisted
      expect(user.email).to eq "github@example.com"
      expect(user.provider).to eq "github"
      expect(user.uid).to eq "123456"
    end
  end
end
