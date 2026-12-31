class Transactions::TaxAnswersController < ApplicationController
  before_action :set_transaction

  def update
    id = params.expect(tax_answer: [ :tax_label_id ])[:tax_label_id]
    first_answer = !@transaction.tax_answered?

    if id.present?
      @transaction.label_for_taxes(Current.user.tax_labels.find(id))
    else
      @transaction.leave_out_of_taxes
    end

    if first_answer
      flash[:tax_answered_id] = @transaction.id
    end

    redirect_back_or_to root_path, status: :see_other
  end

  def destroy
    @transaction.forget_tax_answer
    redirect_back_or_to root_path, status: :see_other
  end

  private
    def set_transaction
      @transaction = Current.user.transactions.find(params.expect(:transaction_id))
    end
end
