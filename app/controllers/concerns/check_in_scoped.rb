module CheckInScoped
  extend ActiveSupport::Concern

  included do
    before_action :set_check_in
  end

  private
    def set_check_in
      month = Period.month(params.fetch(:check_in_month) { params[:month] }, today: Date.current)

      if month.current?
        head :not_found
      else
        @check_in = CheckIn.new(Current.user, month)
      end
    end
end
