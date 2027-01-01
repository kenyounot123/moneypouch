class Category::Usage
  attr_reader :span

  def initialize(user, span)
    @user = user
    @span = span
  end

  def transactions_count(category)
    transaction_counts.fetch(category.id, 0)
  end

  def rules_count(category)
    rule_counts.fetch(category.id, 0)
  end

  def total(category)
    signed(category, span.months.sum { |month| monthly_total(category, month) })
  end

  def usual(category)
    if span.one_month?
      Trends.usual(months_before.index_with { |month| signed(category, monthly_total(category, month)) }, since: first_occurred_on)
    end
  end

  def uncategorized
    [ Category::Uncategorized.spent, Category::Uncategorized.income ].select do |row|
      active?(row) || months(row).values.any?(&:positive?)
    end
  end

  def section_total(categories)
    categories.reject(&:excluded?).sum { |category| total(category) }
  end

  def counts_in_section?(categories)
    categories.any? { |category| active?(category) && !category.excluded? }
  end

  def active?(category)
    active_ids.include?(category.id)
  end

  def last_on(category)
    last_dates[category.id]
  end

  def refunded(category)
    if category.income?
      0
    else
      refunds.fetch(category.id, 0)
    end
  end

  def months(category)
    span.year.months.index_with { |month| signed(category, monthly_total(category, month)) }
  end

  def monthly_average(category)
    months(category).values.sum / span.year.length
  end

  private
    def signed(category, cents)
      if category.income?
        cents
      else
        -cents
      end
    end

    def first_occurred_on
      @first_occurred_on ||= @user.transactions.first_occurred_on
    end

    def transaction_counts
      @transaction_counts ||= @user.transactions.categorized.group(:category_id).count
    end

    def rule_counts
      @rule_counts ||= @user.rules.where.not(category_id: nil).group(:category_id).count
    end

    def counted_in_span
      @user.transactions.individually_counted.categorized.occurred_in(span.range)
    end

    def refunds
      @refunds ||= counted_in_span.money_in.group(:category_id).sum(:amount_in_cents)
    end

    def active_ids
      @active_ids ||= @user.transactions.categorized.occurred_in(span.range).distinct.pluck(:category_id).to_set
        .merge(counted.filter_map { |id, on, _| id if span.range.cover?(on) })
    end

    def last_dates
      @last_dates ||= @user.transactions.categorized.group(:category_id).maximum(:occurred_on)
    end

    def monthly_total(category, month)
      monthly_totals.fetch([ category.id, month.first_day ], 0)
    end

    def monthly_totals
      @monthly_totals ||= counted.each_with_object(Hash.new(0)) { |(id, on, cents), totals| totals[[ id, on.beginning_of_month ]] += cents }
    end

    def counted
      @counted ||= @user.transactions.individually_counted.occurred_in(read_range)
        .pluck(:category_id, :occurred_on, :amount_in_cents)
        .map { |category_id, on, cents| [ category_id || Category::Uncategorized.id_for(cents), on, cents ] }
    end

    def read_range
      [ span.year.range.begin, months_before.first.first_day ].min..span.year.range.end
    end

    def months_before
      @months_before ||= Category::Span.new(last: span.last.previous, length: Trends::USUAL_MONTHS).months
    end
end
