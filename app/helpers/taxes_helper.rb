module TaxesHelper
  SUGGESTIONS_SHOWN = 10

  def month_and_day(date)
    date.strftime("%b %-d")
  end

  def tax_answered_sentence(transaction)
    if transaction.tax_label
      "#{transaction.name} added to #{transaction.tax_label.name}"
    else
      "#{transaction.name} left out of taxes"
    end
  end
end
