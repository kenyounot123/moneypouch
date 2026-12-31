class CheckInsController < ApplicationController
  include CheckInScoped

  def show
    if @check_in.done?
      render :wrapped_up
    else
      @categories = Current.user.categories.alphabetically
      @needing_category = @check_in.needing_category(keeping: flash[:categorized_id])
      @tax_answered = Current.user.transactions.find_by(id: flash[:tax_answered_id])
    end
  end
end
