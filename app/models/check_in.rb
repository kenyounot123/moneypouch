class CheckIn
  ABOUT_USUAL_CENTS = 2_500

  def self.table_name_prefix
    "check_in_"
  end

  Line = Data.define(:category, :spent, :usual) do
    def label
      category&.name || "Uncategorized"
    end

    def difference
      if usual
        spent - usual
      end
    end

    def over_usual
      spent - usual.to_i
    end

    def peak
      [ spent, usual.to_i ].max
    end
  end

  def self.about_usual?(difference)
    difference.abs <= ABOUT_USUAL_CENTS
  end

  attr_reader :month

  def initialize(user, month)
    @user = user
    @month = month
  end

  def income
    total.income
  end

  def spent
    total.spent
  end

  def net
    total.net
  end

  def empty?
    income.zero? && spent.zero? && lines.empty?
  end

  def usual_spent
    return @usual_spent if defined?(@usual_spent)

    months_before = Summary.new(@user.transactions, month.previous).totals.to_h { |total| [ total.period, total.spent ] }
    @usual_spent = Trends.usual(months_before, since: @user.transactions.first_occurred_on)
  end

  def difference
    if usual_spent
      spent - usual_spent
    end
  end

  def mostly
    if difference && !CheckIn.about_usual?(difference)
      direction = difference <=> 0
      largest = against_usual.select(&:category).max_by { |line| line.over_usual * direction }

      if largest && largest.over_usual * direction * 2 >= difference.abs
        largest.category
      end
    end
  end

  def lines
    @lines ||= against_usual
      .select { |line| line.spent.positive? }
      .sort_by { |line| [ line.category ? 0 : 1, -line.spent, line.label.downcase ] }
  end

  def coming_up
    @coming_up ||= trends.upcoming(month.next.first_day)
  end

  def due_on(charge)
    charge.next_on(month.next.first_day)
  end

  def coming_up_total
    coming_up.sum(&:amount)
  end

  def accounts_behind
    @accounts_behind ||= @user.bank_accounts.behind(month).order(:id).to_a
  end

  def possible_duplicates_count
    @user.possible_duplicates(through: month.range.end).count_in(month.range)
  end

  private
    def against_usual
      @against_usual ||= trends.spending_lines.map do |line|
        Line.new(category: line.category, spent: line.series.fetch(trends.current), usual: line.usual&.nonzero?)
      end
    end

    def total
      @total ||= Summary.new(@user.transactions, month).total(month)
    end

    def trends
      @trends ||= Trends.new(@user.transactions, today: month.range.end)
    end
end
