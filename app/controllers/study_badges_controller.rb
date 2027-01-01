class StudyBadgesController < ApplicationController
  before_action :authenticate_user!

  def index
    @current, *@past = StudyBadgeService.cards(current_user)
    @recorded_today = current_user.study_logs.exists?(date: Time.zone.today)
  end
end
