class TaxFolder
  LAST_YEAR_THROUGH_MONTH = 4

  Group = Data.define(:tax_label, :transactions) do
    def spent
      transactions.reject(&:money_in?).sum(&:cost_in_cents)
    end

    def money_in
      transactions.select(&:money_in?).sum(&:amount_in_cents)
    end

    def count
      transactions.size
    end

    def receipts_count
      count - missing_receipts
    end

    def missing_receipts
      transactions.count { |transaction| !transaction.receipt? }
    end
  end

  Suggestion = Data.define(:transaction, :tax_label)

  attr_reader :year

  def self.default_year(today)
    if today.month <= LAST_YEAR_THROUGH_MONTH
      today.year - 1
    else
      today.year
    end
  end

  def initialize(user, year)
    @user = user
    @year = year
  end

  def groups
    @groups ||= begin
      rows = @user.transactions.with_tax_label.occurred_in(dates).latest.includes(:category, :tax_label).with_attached_receipt.group_by(&:tax_label)

      @user.tax_labels.alphabetically.map { |tax_label| Group.new(tax_label:, transactions: rows.fetch(tax_label, [])) }
    end
  end

  def group_for(tax_label)
    groups.find { |group| group.tax_label == tax_label }
  end

  def spent
    groups.sum(&:spent)
  end

  def money_in
    groups.sum(&:money_in)
  end

  def count
    groups.sum(&:count)
  end

  def receipts_count
    groups.sum(&:receipts_count)
  end

  def missing_receipts
    groups.sum(&:missing_receipts)
  end

  def zip
    Archive.new(self).write
  end

  def suggestions(in_month: nil)
    matches = matches_in(in_month&.range || dates)
    tax_labels = @user.tax_labels.index_by(&:id)

    @user.transactions.where(id: matches.keys).latest.map do |transaction|
      Suggestion.new(transaction:, tax_label: tax_labels.fetch(matches.fetch(transaction.id)))
    end
  end

  def latest_finished_month(today:)
    month = Period.new("month", today:, on: [ dates.end, today.prev_month ].min)

    if month.first_day.year == year
      month
    end
  end

  private
    def dates
      Date.new(year).all_year
    end

    def matches_in(range)
      past = PastAnswers.new(@user)

      @user.transactions.awaiting_tax_answer.occurred_in(range).pluck(:id, :name, :category_id)
        .to_h { |id, name, category_id| [ id, past.tax_label_id_for(name, category_id) ] }
        .compact
    end
end
