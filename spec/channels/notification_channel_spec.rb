require 'rails_helper'

RSpec.describe NotificationChannel, type: :channel do
  it "自分あての通知だけを受け取る" do
    user = create(:user)
    stub_connection current_user: user
    subscribe

    expect(subscription).to be_confirmed
    expect(subscription.streams).to eq([ "notification_channel_#{user.id}" ])
  end
end
