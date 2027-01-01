class TaxesController < ApplicationController
  def index
    redirect_to tax_path(TaxFolder.default_year(Date.current))
  end

  def show
    year = params[:year]

    if !year.match?(/\A\d{4}\z/) || year.to_i > Date.current.year
      head :not_found
    else
      @folder = TaxFolder.new(Current.user, year.to_i)
      @suggestions = @folder.suggestions
      month = @folder.latest_finished_month(today: Date.current)

      if month
        @check_in = CheckIn.new(Current.user, month)
      end

      @tax_answered = Current.user.transactions.find_by(id: flash[:tax_answered_id])
    end
  end
end
