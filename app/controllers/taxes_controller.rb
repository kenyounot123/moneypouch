class TaxesController < ApplicationController
  include TaxFolderScoped

  def index
    redirect_to tax_path(TaxFolder.default_year(Date.current))
  end

  def show
    @suggestions = @folder.suggestions
    month = @folder.latest_finished_month(today: Date.current)

    if month
      @check_in = CheckIn.new(Current.user, month)
    end

    @tax_answered = Current.user.transactions.find_by(id: flash[:tax_answered_id])
  end
end
