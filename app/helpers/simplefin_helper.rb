module SimplefinHelper
  SIMPLEFIN_URL = "https://bridge.simplefin.org"
  SIMPLEFIN_CREATE_URL = "https://bridge.simplefin.org/simplefin/create"

  REVIEW_LIST_TITLES = { "duplicates" => "Possible duplicates", "needing_category" => "Need a category", "categorized" => "Categorized for you", "transfers" => "Transfers" }

  def link_to_simplefin(label, url = SIMPLEFIN_URL)
    link_to url, target: "_blank", rel: "noopener", class: "outline-button" do
      safe_join [ label, icon_tag("external", class: "size-3 text-secondary") ]
    end
  end

  def review_list_title(list)
    REVIEW_LIST_TITLES.fetch(list)
  end

  def synced_ago(time)
    minutes = ((Time.current - time) / 60).floor

    if minutes < 1
      "Synced just now"
    elsif minutes < 60
      "Synced #{minutes} min ago"
    elsif minutes < 24 * 60
      "Synced #{minutes / 60} hr ago"
    else
      "Synced #{short_date time.to_date}"
    end
  end

  def review_list_empty(list)
    case list
    when "duplicates" then "No possible duplicates."
    when "needing_category" then "Every row has a category."
    when "categorized" then "Nothing was categorized for you."
    else "No transfers."
    end
  end

  def duplicate_source(duplicate)
    already_here_source(duplicate.typed).upcase_first
  end

  def duplicate_answer_label(answer, duplicate)
    [ answer, duplicate.typed.name, short_date(duplicate.typed.occurred_on), money_flow(duplicate.typed.amount_in_cents) ].join(", ")
  end

  def replacement_choice_label(choice, missing:)
    bank = choice.institution unless missing.same_bank?(choice)
    [ choice.name, bank, (money(choice.balance_in_cents) if choice.balance_in_cents) ].compact.join(" · ")
  end

  def rule_just_made?(rule)
    rule.updated_at > 1.minute.ago
  end

  def rule_summary(rule, rows)
    [ pluralize(rows, "row"), ("just now" if rule_just_made?(rule)) ].compact.join(" · ")
  end

  def need_a_category(count)
    if count == 1
      "1 needs a category"
    else
      "#{count} need a category"
    end
  end
end
