module Transaction::Taxable
  extend ActiveSupport::Concern

  included do
    belongs_to :tax_label, optional: true

    scope :labelled, ->(tax_label) { where(tax_label:) }
    scope :with_tax_label, -> { where.not(tax_label_id: nil) }
    scope :tax_answered, -> { where.not(tax_label_id: nil, left_out_of_taxes: false) }
    scope :awaiting_tax_answer, -> { where(transfer: false, tax_label_id: nil, left_out_of_taxes: false) }
  end

  def tax_answered?
    tax_label_id.present? || left_out_of_taxes?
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

  def take_tax_answer_from(other)
    if tax_label.nil?
      if other.tax_label
        label_for_taxes(other.tax_label)
      elsif other.left_out_of_taxes?
        leave_out_of_taxes
      end
    end
  end
end
