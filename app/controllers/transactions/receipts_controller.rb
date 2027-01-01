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

  def update
    if @transaction.keep_receipt(params.expect(receipt: [ :file ])[:file])
      render_changes
    else
      render_changes status: :unprocessable_entity
    end
  end

  def destroy
    @transaction.remove_receipt
    render_changes
  end

  private
    def set_transaction
      @transaction = Current.user.transactions.find(params.expect(:transaction_id))
    end

    def render_changes(**options)
      if @transaction.tax_label
        @folder = TaxFolder.new(Current.user, @transaction.occurred_on.year)
      end

      render :update, formats: :turbo_stream, **options
    end
end
