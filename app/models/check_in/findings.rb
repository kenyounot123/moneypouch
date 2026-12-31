class CheckIn::Findings
  OF_EACH_KIND = 3
  SMALLEST_RISE_CENTS = 100
  SMALLEST_RISE_PERCENT = 2
  LARGE_PURCHASE_CENTS = 10_000

  def self.price_increase?(from, to)
    rise = to - from
    rise >= SMALLEST_RISE_CENTS && rise * 100 >= from * SMALLEST_RISE_PERCENT
  end

  def initialize(user, month, trends:)
    @user = user
    @month = month
    @trends = trends
  end

  def to_a
    (charged_again + new_monthly_charges + price_increases + large_purchases)
      .uniq(&:key)
      .group_by(&:kind)
      .flat_map { |_, findings| findings.first(OF_EACH_KIND) }
  end

  private
    def charged_again
      to_cancel = @user.check_in_answers.about_months_before(@month).to_cancel_by_name

      again = purchases.filter_map do |purchase|
        answer = to_cancel[purchase.name.downcase]

        if answer && purchase.occurred_on > answer.answered_on
          CheckIn::Finding.new(kind: "charged_again", name: purchase.name, amount_in_cents: purchase.cost_in_cents)
        end
      end

      largest_first(again)
    end

    def new_monthly_charges
      first_month = @month.first_day << 2
      appeared = @trends.recurring.select { |charge| charge.first_on.beginning_of_month == first_month && @month.range.cover?(charge.last_on) }

      found = with_history_before(first_month, appeared).map do |charge|
        CheckIn::Finding.new(kind: "new_monthly_charge", name: charge.name, amount_in_cents: charge.amount, since: charge.first_on)
      end

      largest_first(found)
    end

    def with_history_before(date, charges)
      first_purchases = @user.transactions.spending.occurred_in(charges.map(&:first_on)).includes(:bank_transaction).to_a
      bank_starts = @user.bank_transactions.first_occurred_on_by_account
      own_start = @user.transactions.typed_in.first_occurred_on

      charges.select do |charge|
        first = first_purchases.find { |purchase| purchase.occurred_on == charge.first_on && purchase.name.downcase == charge.name.downcase }

        if first.from_bank?
          start = bank_starts[first.bank_account_id]
        else
          start = own_start
        end

        start < date
      end
    end

    def price_increases
      this_month = purchases.group_by { |purchase| purchase.name.downcase }

      rises = recurring_as_of_last_month.filter_map do |charge|
        smallest = this_month.fetch(charge.name.downcase, []).map(&:cost_in_cents).min

        if smallest && self.class.price_increase?(charge.amount, smallest)
          CheckIn::Finding.new(kind: "price_increase", name: charge.name, amount_in_cents: smallest, previous_amount_in_cents: charge.amount)
        end
      end

      rises.sort_by { |finding| [ -finding.rise_in_cents, finding.key ] }
    end

    def large_purchases
      if @trends.ready?
        lines = @trends.spending_lines.index_by(&:category)
        recurring = (@trends.recurring + recurring_as_of_last_month).to_set { |charge| charge.name.downcase }

        large = purchases.filter_map do |purchase|
          if purchase.category && purchase.cost_in_cents >= LARGE_PURCHASE_CENTS && !recurring.include?(purchase.name.downcase)
            usual = lines[purchase.category]&.usual.to_i

            if purchase.cost_in_cents > usual
              CheckIn::Finding.new(kind: "large_purchase", name: purchase.name, amount_in_cents: purchase.cost_in_cents, category: purchase.category, usual:)
            end
          end
        end

        largest_first(large)
      else
        []
      end
    end

    def largest_first(findings)
      findings.sort_by { |finding| [ -finding.amount_in_cents, finding.key ] }
    end

    def purchases
      @purchases ||= @user.transactions.spending.money_out.occurred_in(@month.range).includes(:category).order(:occurred_on, :id).to_a
    end

    def recurring_as_of_last_month
      @recurring_as_of_last_month ||= Trends.new(@user.transactions, today: @month.previous.range.end).recurring
    end
end
