class Transaction < ApplicationRecord
  include Bankable, Broadcastable, Categorizable, Discardable, Exportable, Importable, Mergeable, Receiptable, Searchable, Taxable

  RECENT_ROWS = 7

  belongs_to :user

  normalizes :note, with: ->(note) { note.strip.presence }

  validates :name, presence: { message: Shorthand::MISSING_NAME }

  before_update :drop_stale_shorthand, if: -> { name_changed? || amount_in_cents_changed? || occurred_on_changed? }

  scope :latest, -> { order(occurred_on: :desc, id: :desc) }
  scope :occurred_in, ->(dates) { where(occurred_on: dates) }
  scope :individually_counted, -> { where(transfer: false, excluded: false) }
  scope :counted, -> { where(counted_sql) }
  scope :money_in, -> { where(amount_in_cents: 0..) }
  scope :money_out, -> { where(amount_in_cents: ...0) }
  scope :spending, -> { counted.and(where(category: Category.spending).or(uncategorized.money_out)) }
  scope :incoming, -> { counted.and(where(category: Category.income).or(uncategorized.money_in)) }
  scope :listed, -> { latest.includes(:category, :bank_transaction) }
  scope :uncategorized, -> { where(category_id: nil, transfer: false) }
  scope :categorized, -> { where.not(category_id: nil) }
  scope :transfers, -> { where(transfer: true) }
  scope :in_category, ->(category) { where(category:) }

  def self.recent(keeping:)
    ids = where(id: keeping.compact).ids
    ids += needing_category.latest.where.not(id: ids).limit(RECENT_ROWS - ids.size).ids
    ids += latest.where.not(id: ids).limit(RECENT_ROWS - ids.size).ids

    listed.where(id: ids)
  end

  def self.names_by_key
    order(:occurred_on, :id).pluck(:name).index_by(&:downcase)
  end

  def self.counted_sql
    "NOT transactions.transfer AND NOT transactions.excluded AND (transactions.category_id IS NULL OR transactions.category_id NOT IN (#{Category.excluded.select(:id).to_sql}))"
  end

  def self.first_occurred_on
    minimum(:occurred_on)
  end

  def self.spent
    -spending.sum(:amount_in_cents)
  end

  def self.net
    counted.sum(:amount_in_cents)
  end

  def self.income
    incoming.sum(:amount_in_cents)
  end

  def counted?
    !transfer? && !excluded? && !excluded_by_category?
  end

  def left_out_of_totals?
    excluded? || excluded_by_category?
  end

  def excluded_by_category?
    category&.excluded? || false
  end

  def exclude
    update!(excluded: true)
  end

  def include_in_totals
    update!(excluded: false)
  end

  def money_in?
    !amount_in_cents.negative?
  end

  def cost_in_cents
    -amount_in_cents
  end

  def categorize(categorization)
    self.class.transaction do
      if paired? && !categorization.transfer?
        bank_transaction.unpair
      end

      update!(categorization:)
    end
  end

  def categorize_as(category:, transfer:)
    categorize Transaction::Categorization.from(category:, transfer:, categories: user.categories, money_in: money_in?)
  end

  private
    def drop_stale_shorthand
      self.shorthand = nil
    end
end
