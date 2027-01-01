require 'rails_helper'

RSpec.describe "パスワード再設定のメール", type: :mailer do
  it "Resendに、宛先・件名・本文を渡す" do
    user = create(:user, email: "hanako@example.com")
    mail = Devise::Mailer.reset_password_instructions(user, "token-for-test")
    mail.from = "noreply@example.com"
    allow(Resend).to receive(:api_key).and_return("key-for-test")
    mail.delivery_method(Resend::Mailer, {})

    expect(Resend::Emails).to receive(:send) do |params, **|
      expect(params).to include(from: "noreply@example.com", to: [ "hanako@example.com" ], subject: "パスワードの再設定について")
      expect(params[:html]).to include("token-for-test")
      { id: "test" }
    end
    mail.deliver_now
  end
end
