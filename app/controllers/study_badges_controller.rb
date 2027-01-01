class StudyBadgesController < ApplicationController
  before_action :authenticate_user!

  def index
    @badges = StudyBadgeService.new(current_user).items
  end
end
