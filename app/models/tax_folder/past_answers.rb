class TaxFolder::PastAnswers
  TIMES_TO_LEARN_FROM_A_CATEGORY = 2

  def initialize(user)
    answers = user.transactions.tax_answered.latest.pluck(:name, :category_id, :tax_label_id)
    income = user.categories.income.ids

    @by_name = answers.reverse.to_h { |name, _, tax_label_id| [ name.downcase, tax_label_id ] }
    @by_category = answers.group_by { |_, category_id, _| category_id }.except(nil, *income)
      .transform_values { |rows| usual_tax_label_id(rows.map(&:last)) }
  end

  def tax_label_id_for(name, category_id)
    @by_name.fetch(name.downcase) { @by_category[category_id] }
  end

  private
    def usual_tax_label_id(tax_label_ids)
      labelled = tax_label_ids.compact
      most_used, times = labelled.tally.max_by(&:last)

      if times.to_i >= TIMES_TO_LEARN_FROM_A_CATEGORY && labelled.size * 2 > tax_label_ids.size
        most_used
      end
    end
end
