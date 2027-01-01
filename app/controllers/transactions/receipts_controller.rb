class Transactions::ReceiptsController < ApplicationController
  unavailable_in_demo
  before_action :set_transaction

  def show
    receipt = @transaction.receipt

    if receipt.attached?
      response.headers["Cache-Control"] = "private, no-store"
      send_data receipt.download, filename: receipt.filename.sanitized, type: receipt.content_type, disposition: :inline
    else
      head :not_found
    end
  rescue ActiveStorage::FileNotFoundError
    head :not_found
  end

  private
    def set_transaction
      @transaction = Current.user.transactions.find(params.expect(:transaction_id))
    end
end
