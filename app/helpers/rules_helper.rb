module RulesHelper
  def rule_count_label(rows)
    "#{number_with_delimiter rows} with this name"
  end

  def rule_category_button_label(rule)
    "#{category_field_value(rule)}, category for “#{rule.name}”"
  end

  def forget_rule_question(rule)
    "Forget the rule for “#{rule.name}”? Transactions already there keep their category. New ones won't get it."
  end
end
