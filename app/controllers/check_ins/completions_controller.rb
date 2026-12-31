class CheckIns::CompletionsController < ApplicationController
  include CheckInScoped

  def create
    @check_in.finish
    redirect_to check_in_path(params[:check_in_month]), status: :see_other
  end

  def destroy
    @check_in.reopen
    redirect_to check_in_path(params[:check_in_month]), status: :see_other
  end
end
