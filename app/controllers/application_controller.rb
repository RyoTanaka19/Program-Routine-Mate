# frozen_string_literal: true

class ApplicationController < ActionController::Base
  before_action :configure_permitted_parameters, if: :devise_controller?

  protected

  # 開こうとしていた画面があれば、そこへ戻す
  def after_sign_in_path_for(resource)
    stored_location_for(resource) || study_logs_path
  end

  def after_sign_out_path_for(resource_or_scope)
    root_path
  end

  # 公開先（Render）では間にCloudflareが入るため、本人の接続元は CF-Connecting-IP で受け取る
  def client_ip
    request.headers["CF-Connecting-IP"].presence || request.remote_ip
  end

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: [ :name, :terms_agreed ])
  end
end
