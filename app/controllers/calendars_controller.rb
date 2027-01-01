class CalendarsController < ApplicationController
  before_action :authenticate_user!

  def show
    @calendar = StudyCalendar.new(current_user, month: params[:month], day: params[:day])
    @genre = current_user.current_genre
    @days = @genre ? @genre.continuous_days : 0
  end
end
