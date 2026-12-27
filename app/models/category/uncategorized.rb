class Category::Uncategorized
  include ActiveModel::Conversion
  extend ActiveModel::Naming

  NAME = "Uncategorized"

  def self.spent
    new(income: false)
  end

  def self.income
    new(income: true)
  end

  def self.id_for(amount_in_cents)
    if amount_in_cents.negative?
      spent.id
    else
      income.id
    end
  end

  def initialize(income:)
    @income = income
  end

  def id
    if income?
      "income"
    else
      "spent"
    end
  end

  def name
    NAME
  end

  def income?
    @income
  end

  def excluded?
    false
  end

  def default_income?
    false
  end

  def needs_category?
    true
  end

  def has_page?
    false
  end

  def search_words(_categories)
    [ Transaction::Query::NEEDS, (income? ? "+" : "-") ]
  end
end
