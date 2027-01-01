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

  it "届かない形のメールアドレスは無効" do
    [ "abc@abc", "abc", "abc@", "@example.com", "a b@example.com", "abc@example.c", "abc@.com", "abc@example..com" ].each do |email|
      user = build(:user, email: email)
      expect(user).not_to be_valid, email
      expect(user.errors[:email]).to include("の形が正しくありません")
    end
    [ "abc@example.com", "a.b+c@mail.example.co.jp", "abc..d.@docomo.ne.jp" ].each { |email| expect(build(:user, email: email)).to be_valid, email }
  end

  it "@の後ろがメールを受け取れない宛先なら無効（変えないときは調べない）" do
    user = create(:user)
    allow(MailDomain).to receive(:accepts_mail?).and_return(false)
    expect(build(:user, provider: nil, uid: nil)).not_to be_valid
    expect(user.update(name: "新しい名前")).to be true
    expect(user.update(email: "new@gmial.con")).to be false
  end

  it "パスワードは8文字以上でなければ無効" do
    expect(build(:user, password: "a" * 7, password_confirmation: "a" * 7)).not_to be_valid
    expect(build(:user, password: "a" * 8, password_confirmation: "a" * 8)).to be_valid
  end

  it "ユーザー名は20文字まで" do
    expect(build(:user, name: "あ" * 20)).to be_valid
    expect(build(:user, name: "あ" * 21)).not_to be_valid
  end

  it "前から長い名前の人も、名前以外は変えられる" do
    user = create(:user)
    user.update_column(:name, "あ" * 30)
    expect(user.update(self_introduction: "自己紹介")).to be true
  end

  it "uidが空の人は、何人でも登録できる" do
    create(:user, provider: nil, uid: nil)
    expect(build(:user, provider: nil, uid: nil)).to be_valid
  end

  it "同じサービスの同じuidでは、1人しか登録できない" do
    create(:user, provider: "google_oauth2", uid: "1")
    expect(build(:user, provider: "google_oauth2", uid: "1")).not_to be_valid
    expect(build(:user, provider: "other", uid: "1")).to be_valid
  end

  describe '.from_omniauth' do
    let(:auth_info) do
      OmniAuth::AuthHash.new({
        provider: "google_oauth2",
        uid: "123456",
        info: {
          name: "Google User",
          email: "google@example.com"
        }
      })
    end

    it "既存ユーザーがproviderとuidで見つかる場合、そのユーザーを返す" do
      existing_user = create(:user, provider: "google_oauth2", uid: "123456")
      expect(User.from_omniauth(auth_info)).to eq existing_user
    end

    it "メールが一致するユーザーがいればproviderとuidを更新して返す" do
      existing_user = create(:user, email: "google@example.com", provider: nil, uid: nil)
      updated_user = User.from_omniauth(auth_info)
      expect(updated_user).to eq existing_user
      expect(updated_user.provider).to eq "google_oauth2"
      expect(updated_user.uid).to eq "123456"
    end

    it "つないだあとは、前のパスワードとログイン中の状態が使えなくなる" do
      existing_user = create(:user, email: "google@example.com", provider: nil, uid: nil, password: "password123")
      session = User.serialize_into_session(existing_user)
      User.from_omniauth(auth_info)

      expect(existing_user.reload.valid_password?("password123")).to be false
      expect(User.serialize_from_session(*session)).to be_nil
    end

    it "すでに別のサービスで登録した人の情報は変えない" do
      existing_user = create(:user, email: "google@example.com", provider: "other", uid: "999", password: "password123")

      expect(User.from_omniauth(auth_info)).to eq existing_user
      expect(existing_user.reload).to have_attributes(provider: "other", uid: "999")
      expect(existing_user.valid_password?("password123")).to be true
    end

    it "Googleの名前が長くても登録できる" do
      auth_info.info.name = "あ" * 30
      expect(User.from_omniauth(auth_info)).to have_attributes(persisted?: true, name: "あ" * 20)
    end

    it "新規ユーザーを作成して返す" do
      user = User.from_omniauth(auth_info)
      expect(user).to be_persisted
      expect(user.email).to eq "google@example.com"
      expect(user.provider).to eq "google_oauth2"
      expect(user.uid).to eq "123456"
    end
  end
end
