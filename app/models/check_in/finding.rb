class CheckIn::Finding < Data.define(:kind, :name, :amount_in_cents, :previous_amount_in_cents, :since, :category, :usual, :answer)
  def initialize(kind:, name:, amount_in_cents:, previous_amount_in_cents: nil, since: nil, category: nil, usual: nil, answer: nil)
    super
  end

  def key
    name.downcase
  end

  def question
    [ kind, key, amount_in_cents ]
  end

  def charge?
    kind != "large_purchase"
  end

  def rise_in_cents
    amount_in_cents - previous_amount_in_cents
  end
end
