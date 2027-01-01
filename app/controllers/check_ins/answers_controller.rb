class CheckIns::AnswersController < ApplicationController
  include CheckInScoped

  def create
    given = answer_params
    @check_in.answer(kind: given[:kind], name: given[:name], amount_in_cents: given[:amount_in_cents], to_cancel: given[:to_cancel])
    redirect_to check_in_path(params[:check_in_month]), status: :see_other
  end

  def destroy
    @check_in.take_back(params[:id])
    redirect_to check_in_path(params[:check_in_month]), status: :see_other
  end

  private
    def answer_params
      params.expect(answer: [ :kind, :name, :amount_in_cents, :to_cancel ])
    end
end
