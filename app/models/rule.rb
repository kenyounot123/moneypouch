class Rule < ApplicationRecord
  include Categorizable

  belongs_to :user

  validate :has_a_category_or_transfer

  scope :latest, -> { order(updated_at: :desc, id: :desc) }
  scope :alphabetically, -> { order(Arel.sql("lower(name)"), :id) }

  def self.with_row_counts
    rules = includes(:category, :user).to_a
    counts = rules.map(&:user).uniq.index_with { |user| user.bank_transactions.count_by_name }

    rules.index_with { |rule| counts.fetch(rule.user).fetch(rule.name_key, 0) }
  end

  def matches?(name)
    name.key == name_key
  end

  def money_in?
    category.present? && category.income?
  end

  def categorize_as(category:, transfer:)
    self.categorization = Transaction::Categorization.from(category:, transfer:, categories: user.categories, money_in: money_in?)

    if valid?
      save_and_apply
      true
    else
      false
    end
  end

  def save_and_apply
    transaction do
      save!
      apply_to_uncategorized
    end
  end

  def apply_to_uncategorized
    user.transactions_named(name_key).needing_category.update_all(category_id:, transfer:)
  end

  private
    def has_a_category_or_transfer
      if categorization.none?
        errors.add(:base, "A rule needs a category or Transfer. To stop using it, choose Forget.")
      end
    end
end
