class WelcomeController < ApplicationController
  def index
    transactions = Current.user.transactions
    @added = transactions.find_by(id: flash[:added_id])
    @recent = transactions.recent(keeping: [ flash[:added_id], flash[:categorized_id] ])
    @needing_category_count = transactions.needing_category.count
    @categories = Current.user.categories.alphabetically
    @period = Period.new(params[:period], today: Date.current)
    @spending = Spending.new(transactions, @period)
    trends = Trends.new(transactions, today: Date.current)
    @coming_up = trends.coming_up
    @check_in = CheckIn.ready_for(Current.user, today: Date.current, trends:) unless turbo_frame_request?
    @chart = Chart.new(params[:chart])
    @summary = Summary.new(transactions, @period) if @chart.summary?
    @focus = Period.new(@period.kind, today: Date.current, on: params[:focus]) if @chart.summary? && params[:focus].present?
    @get_started = Current.user.get_started
    @simplefin_access = Current.user.simplefin_access
    @sync_state = Current.user.sync_state
    @review = @simplefin_access&.review
    @missing_accounts = @simplefin_access&.missing_accounts || []
  end
end
