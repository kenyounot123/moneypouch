class CheckInsController < ApplicationController
  include CheckInScoped

  def show
    @categories = Current.user.categories.alphabetically
    @needing_category = @check_in.needing_category(keeping: flash[:categorized_id])
  end
end
