class ContactsController < ApplicationController
  MAX_PER_MINUTE = 3 # 同じ人が、1分に送れる回数
  MAX_PER_DAY = 50   # 全員の合計で、1日に送れる回数（パスワード再設定のメールの分まで使い切らないようにする）

  def new
    # ログイン中の人は、名前とメールアドレスをはじめから入れておく
    @contact = Contact.new(name: current_user&.name, email: current_user&.email)
  end

  def create
    @contact = Contact.new(contact_params)
    return render :new, status: :unprocessable_content if @contact.invalid?
    return fail_with(:too_many) if over_limit?(sender_key, MAX_PER_MINUTE, 1.minute)
    return fail_with(:daily_limit) if over_limit?("contact:total", MAX_PER_DAY, 1.day)

    ContactMailer.received(@contact).deliver_now
    redirect_to contact_path, notice: t("contacts.sent")
  rescue StandardError => e
    # どこにも保存していないため、送れなかったことを必ず画面に伝える
    Rails.logger.error("[Contact] 送信できませんでした: #{e.class}")
    fail_with(:failed)
  end

  private

  def contact_params
    params.fetch(:contact, {}).permit(:name, :email, :message)
  end

  # 入力の間違いは数えず、メールを送る分だけを数える
  def over_limit?(key, max, period)
    Rails.cache.increment(key, 1, expires_in: period).to_i > max
  end

  # 公開先（Render）では間にCloudflareが入るため、本人の接続元は CF-Connecting-IP で受け取る
  def sender_key
    "contact:#{current_user&.id || request.headers['CF-Connecting-IP'].presence || request.remote_ip}"
  end

  # 書いた文章を残したまま知らせる
  def fail_with(reason)
    @contact.errors.add(:base, t("contacts.#{reason}"))
    render :new, status: :unprocessable_content
  end
end
