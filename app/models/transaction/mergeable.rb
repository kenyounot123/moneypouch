module Transaction::Mergeable
  extend ActiveSupport::Concern

  included do
    has_many :duplicate_answers, foreign_key: :typed_transaction_id, inverse_of: :typed_transaction

    scope :possibly_repeating, -> { counted.typed_in.where.not(amount_in_cents: 0) }
    scope :possibly_repeated, -> { counted.added_by_bank.joins(:bank_transaction).merge(BankTransaction.unmerged) }
  end

  def merge_into(bank_rows)
    answer_duplicate(bank_rows, same: true)
    bank_rows.each { |bank_row| bank_row.fill_in_from(self) }
    hand_receipt_to(bank_rows)
    discard
  end

  def keep_apart_from(bank_rows)
    answer_duplicate(bank_rows, same: false)
  end

  def absorb(copy)
    if copy.kept?
      if kept?
        fill_in_from(copy)
        update!(excluded: excluded? && copy.excluded?)
        copy.hand_receipt_to([ self ])
      else
        categorize(copy.categorization) unless paired? && bank_transaction.transfer_partner.linked_transaction.kept?
        update!(note: copy.note, excluded: copy.excluded?, tax_label: copy.tax_label, left_out_of_taxes: copy.left_out_of_taxes?, discarded_at: nil)
        take_receipt_of(copy)
      end
    end

    if copy.receipt?
      copy.discard
    else
      copy.destroy!
    end
  end

  def fill_in_from(typed)
    if needs_category?
      categorize(typed.categorization)
    end

    if note.blank?
      update!(note: typed.note)
    end

    take_tax_answer_from(typed)
  end

  private
    def answer_duplicate(bank_rows, same:)
      duplicate_answers.create!(bank_rows.map { |bank_row| { bank_transaction_id: bank_row.bank_transaction_id, same: } })
    end
end
