class CheckIn
  ABOUT_USUAL_CENTS = 2_500
  NEEDING_CATEGORY_SHOWN = 3
  TAX_SUGGESTIONS_SHOWN = 3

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

  ToCancel = Data.define(:name, :amount_in_cents)

  def self.about_usual?(difference)
    difference.abs <= ABOUT_USUAL_CENTS
  end

  def self.ready_for(user, today:, trends: Trends.new(user.transactions, today:))
    last_month = Period.new("month", today:).previous
    check_in = new(user, last_month)

    if !check_in.done? && check_in.transactions? && trends.ready?
      check_in
    end
  end

  attr_reader :month

  def initialize(user, month)
    @user = user
    @month = month
  end

  def finish
    @user.check_in_completions.create!(month: month.first_day)
    Transaction.refresh_screens_of(@user)
  rescue ActiveRecord::RecordNotUnique
  end

  def reopen
    @user.check_in_completions.about(month).delete_all
    Transaction.refresh_screens_of(@user)
  end

  def done?
    @user.check_in_completions.about(month).exists?
  end

  def transactions?
    @user.transactions.occurred_in(month.range).exists?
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

  def findings
    @findings ||= begin
      answers = @user.check_in_answers.about(month).index_by(&:question)

      Findings.new(@user, month, trends:).to_a.map { |finding| finding.with(answer: answers[finding.question]) }
    end
  end

  def answer(kind:, name:, amount_in_cents:, to_cancel:)
    question = [ kind, name.to_s.downcase, amount_in_cents.to_i ]
    finding = findings.find { |found| found.question == question }

    if finding
      kept = @user.check_in_answers.about(month).find_or_initialize_by(kind: finding.kind, name: finding.key, amount_in_cents: finding.amount_in_cents)
      kept.record(to_cancel: finding.charge? && ActiveModel::Type::Boolean.new.cast(to_cancel))
    end
  rescue ActiveRecord::RecordNotUnique
    retry
  end

  def take_back(answer_id)
    @user.check_in_answers.about(month).find(answer_id).destroy!
  end

  def started?
    findings.any?(&:answer)
  end

  def tax_folder
    @tax_folder ||= TaxFolder.new(@user, month.first_day.year)
  end

  def asks_about_taxes?
    if @asks_about_taxes.nil?
      @asks_about_taxes = @user.transactions.with_tax_label.exists?
    end

    @asks_about_taxes
  end

  def tax_suggestions
    @tax_suggestions ||= tax_folder.suggestions(in_month: month)
  end

  def step_count
    steps = findings.size + 1

    if asks_about_taxes?
      steps += 1
    end

    steps
  end

  def looked_at_count
    looked_at = findings.count(&:answer)

    if needing_category_count.zero?
      looked_at += 1
    end

    if asks_about_taxes? && tax_suggestions.empty?
      looked_at += 1
    end

    looked_at
  end

  def left_count
    step_count - looked_at_count
  end

  def needing_category(keeping: nil)
    in_month = @user.transactions.occurred_in(month.range)
    ids = in_month.where(id: keeping).ids
    ids += in_month.needing_category.latest.where.not(id: ids).limit(NEEDING_CATEGORY_SHOWN - ids.size).ids

    in_month.listed.where(id: ids)
  end

  def needing_category_count
    @needing_category_count ||= @user.transactions.occurred_in(month.range).needing_category.count
  end

  def to_cancel?(charge)
    to_cancel.key?(charge.name.downcase)
  end

  def still_to_cancel
    answers = to_cancel.values_at(*@user.check_in_answers.about(month).pluck(:name).uniq).compact

    if answers.any?
      names = @user.transactions.names_by_key

      answers
        .map { |answer| ToCancel.new(name: names.fetch(answer.name, answer.name), amount_in_cents: answer.amount_in_cents) }
        .sort_by { |charge| [ -charge.amount_in_cents, charge.name.downcase ] }
    else
      []
    end
  end

  private
    def to_cancel
      @to_cancel ||= @user.check_in_answers.to_cancel_by_name
    end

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
