module Transaction::Taxable
  extend ActiveSupport::Concern

  included do
    belongs_to :tax_label, optional: true
  end

  def label_for_taxes(tax_label)
    update!(tax_label:, left_out_of_taxes: false)
  end

  def leave_out_of_taxes
    update!(tax_label: nil, left_out_of_taxes: true)
  end

  def forget_tax_answer
    update!(tax_label: nil, left_out_of_taxes: false)
  end
end
