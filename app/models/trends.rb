class Trends
  include Notable

  MONTHS = 12
  FULL_MONTHS_NEEDED = 2
  USUAL_MONTHS = 6
  USUAL_MONTHS_WITH_MONEY = 2
  REGULAR_MONTHS = 3
  CHARGE_AMOUNT_SPREAD = 0.2
  CHARGE_STOPPED_AFTER = 45
  COMING_UP = 3

  Month = Data.define(:month, :income, :spent) do
    def net
      income - spent
    end

    def positive_net
      net if net.positive?
    end

    def partial?
      month.current?
    end
  end

  Line = Data.define(:category, :series, :usual) do
    def label
      category&.name || "Uncategorized"
    end

    def total
      series.values.sum
    end
  end

  Recurring = Data.define(:name, :amount, :previous_amount, :day, :first_on, :last_on) do
    def next_on(today)
      (1..).lazy.map { |ahead| usual_day_of(last_on >> ahead) }.find { |on| on >= today }
    end

    private
      def usual_day_of(month)
        month.change(day: [ day, month.end_of_month.day ].min)
      end
  end

  Source = Data.define(:name, :total, :days, :first_on)

  Entry = Data.define(:on, :category_id, :name, :cents)
  private_constant :Entry

  def self.usual(cents_by_month, since:)
    with_history = cents_by_month.select { |month, _| since && month.range.end >= since }
    recent = with_history.values.last(USUAL_MONTHS).map { |cents| [ cents, 0 ].max }

    if recent.count(&:positive?) >= USUAL_MONTHS_WITH_MONEY
      median(recent)
    end
  end

  def self.median(values)
    sorted = values.sort
    middle = sorted.size / 2

    if sorted.size.odd?
      sorted[middle]
    else
      (sorted[middle - 1] + sorted[middle]) / 2
    end
  end

  attr_reader :today

  def initialize(transactions, today:)
    @transactions = transactions
    @today = today
  end

  def periods
    @periods ||= (1...MONTHS).each_with_object([ Period.new("month", today:) ]) { |_, periods| periods.unshift(periods.first.previous) }
  end

  def current
    periods.last
  end

  def last_full
    periods[-2]
  end

  def recurring
    charges.select { |charge| charge.last_on >= today - CHARGE_STOPPED_AFTER }
  end

  def stopped
    charges - recurring
  end

  def recurring_total
    recurring.sum(&:amount)
  end

  def coming_up
    upcoming(today).first(COMING_UP)
  end

  def upcoming(from)
    recurring.sort_by { |charge| [ charge.next_on(from), -charge.amount, charge.name.downcase ] }
  end

  def sources
    @sources ||= income_entries.group_by { |entry| entry.name.downcase }
      .filter_map { |_, rows| source_from(rows) }
      .sort_by { |source| [ -source.total, source.name.downcase ] }
  end

  def spending_lines
    @spending_lines ||= lines_from(spending_series)
  end

  def months
    @months ||= periods.map do |period|
      Month.new(month: period, income: total_in(income_series, period), spent: total_in(spending_series, period))
    end
  end

  def income
    months.sum(&:income)
  end

  def spent
    months.sum(&:spent)
  end

  def positive_net
    net = income - spent
    net if net.positive?
  end

  def full_months_with_data
    @full_months_with_data ||= (spending_entries + income_entries).map { |entry| period_of(entry.on) }.uniq.count { |period| !period.current? }
  end

  def ready?
    full_months_with_data >= FULL_MONTHS_NEEDED
  end

  private
    def spending_entries
      @spending_entries ||= entries(@transactions.spending, sign: -1)
    end

    def income_entries
      @income_entries ||= entries(@transactions.incoming, sign: 1)
    end

    def entries(scope, sign:)
      scope.occurred_in(periods.first.first_day..periods.last.range.end)
        .pluck(:occurred_on, :category_id, :name, :amount_in_cents)
        .map { |on, category_id, name, cents| Entry.new(on:, category_id:, name:, cents: cents * sign) }
    end

    def spending_series
      @spending_series ||= series_by_category(spending_entries)
    end

    def income_series
      @income_series ||= series_by_category(income_entries)
    end

    def series_by_category(entries)
      entries.group_by(&:category_id)
        .transform_values do |rows|
          series = periods.index_with(0)
          rows.each { |row| series[period_of(row.on)] += row.cents }
          series.transform_values { |cents| [ cents, 0 ].max }
        end
        .select { |_, series| series.values.any?(&:positive?) }
    end

    def charges
      @charges ||= spending_entries.group_by { |entry| entry.name.downcase }
        .filter_map { |_, rows| recurring_from(rows.sort_by(&:on)) }
        .sort_by { |charge| [ -charge.amount, charge.name.downcase ] }
    end

    def recurring_from(rows)
      months = rows.map { |row| row.on.beginning_of_month }.uniq.size
      typical = self.class.median(rows.map(&:cents))
      steady = typical.positive? && rows.all? { |row| (row.cents - typical).abs <= typical * CHARGE_AMOUNT_SPREAD }

      if months >= REGULAR_MONTHS && rows.size <= months && steady
        latest, before = rows.last, rows[-2]
        Recurring.new(name: latest.name, amount: latest.cents, previous_amount: (before.cents unless before.cents == latest.cents),
          day: self.class.median(rows.map { |row| row.on.day }), first_on: rows.first.on, last_on: latest.on)
      end
    end

    def source_from(rows)
      total = rows.sum(&:cents)

      if total.positive?
        days = rows.group_by { |row| row.on.day }.select { |_, same_day| same_day.map { |row| row.on.beginning_of_month }.uniq.size >= REGULAR_MONTHS }.keys.sort
        Source.new(name: rows.max_by(&:on).name, total:, days:, first_on: rows.map(&:on).min)
      end
    end

    def lines_from(all_series)
      categories = Category.where(id: all_series.keys.compact).index_by(&:id)

      all_series.map { |category_id, series| Line.new(category: categories[category_id], series:, usual: usual_of(series)) }
        .sort_by { |line| [ -line.total, line.label.downcase ] }
    end

    def usual_of(series)
      self.class.usual(series.except(current), since: first_occurred_on)
    end

    def first_occurred_on
      @first_occurred_on ||= @transactions.first_occurred_on
    end

    def total_in(all_series, period)
      all_series.each_value.sum { |series| series.fetch(period) }
    end

    def period_of(date)
      periods_by_start.fetch(date.beginning_of_month)
    end

    def periods_by_start
      @periods_by_start ||= periods.index_by(&:first_day)
    end
end
