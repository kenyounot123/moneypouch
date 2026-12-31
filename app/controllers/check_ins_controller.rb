class CheckInsController < ApplicationController
  include CheckInScoped

  def show
    if @check_in.done?
      render :wrapped_up
    else
      @categories = Current.user.categories.alphabetically
      @needing_category = @check_in.needing_category(keeping: flash[:categorized_id])
    end
  end
end
