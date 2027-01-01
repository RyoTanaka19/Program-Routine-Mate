require 'rails_helper'

RSpec.describe "お問い合わせ", type: :request do
  let(:input) { { name: "花子", email: "hanako@example.com", message: "A & B <b>が動きません</b>\r\n2行目" } }
  let(:mails) { ActionMailer::Base.deliveries }

  before do
    mails.clear
    stub_const("ENV", ENV.to_h.merge("CONTACT_TO_ADDRESS" => "owner@example.com"))
    allow(Devise).to receive(:mailer_sender).and_return("noreply@example.com")
    allow(Rails).to receive(:cache).and_return(ActiveSupport::Cache::MemoryStore.new)
  end

  def send_contact(**changes)
    post contact_path, params: { contact: input.merge(changes) }
  end

  it "ログインしていなくても送れて、運営者にメールが届く" do
    send_contact
    expect(response).to redirect_to(contact_path)
    follow_redirect!
    expect(response.body).to include("お問い合わせを送信しました")

    mail = mails.sole
    expect(mail.to).to eq([ "owner@example.com" ])
    expect(mail.reply_to).to eq([ "hanako@example.com" ])
    expect(mail.body.decoded).to include("花子", "A & B <b>が動きません</b>\n2行目")
  end

  it "ログイン中は、名前とメールアドレスが最初から入っている" do
    user = create(:user)
    sign_in user
    get contact_path
    page = Nokogiri::HTML(response.body)
    expect(page.at_css("#contact_name")["value"]).to eq(user.name)
    expect(page.at_css("#contact_email")["value"]).to eq(user.email)
  end

  it "入力に間違いがあれば送らず、書いた文章を残す" do
    [ { name: "" }, { name: "あ" * 51 }, { name: "花子\nBcc: a@example.com" }, { email: "abc@abc" }, { message: " " }, { message: "あ" * 1001 } ].each do |changes|
      send_contact(**changes)
      expect(response).to have_http_status(:unprocessable_content), changes.to_s
    end
    send_contact(email: "")
    expect(response.body).to include("メールアドレスを入力してください", "が動きません")
    expect(mails).to be_empty
  end

  it "改行を1文字と数えて、1000文字まで送れる" do
    send_contact(message: "あ\r\n" * 500)
    expect(mails.size).to eq(1)
  end

  it "同じ人は1分に3回まで。入力の間違いは数えない" do
    4.times { send_contact(name: "") }
    4.times { send_contact }
    expect(mails.size).to eq(3)
    expect(response.body).to include("送信の回数が多すぎます", "が動きません")
  end

  it "全員の合計で、1日に50回まで" do
    Rails.cache.write("contact:total", 50, raw: true)
    send_contact
    expect(mails).to be_empty
    expect(response.body).to include("上限に達しました")
  end

  it "送れなかったときは、そのことを伝える" do
    allow(ContactMailer).to receive(:received).and_raise(Net::OpenTimeout)
    send_contact
    expect(response.body).to include("送信できませんでした", "が動きません")
  end

  it "前の場所（/form）を開いた人も、新しい画面に移る" do
    get "/form"
    expect(response).to redirect_to("/contact")
  end
end
