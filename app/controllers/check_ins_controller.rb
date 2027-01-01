class CheckInsController < ApplicationController
  def show
    month = Period.month(params[:month], today: Date.current)

    if month.current?
      head :not_found
    else
      @check_in = CheckIn.new(Current.user, month)
    end
  end
end
