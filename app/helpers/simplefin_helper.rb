module SimplefinHelper
  SIMPLEFIN_URL = "https://bridge.simplefin.org"
  SIMPLEFIN_CREATE_URL = "https://bridge.simplefin.org/simplefin/create"

  REVIEW_LIST_TITLES = { "duplicates" => "Possible duplicates", "needing_category" => "Need a category", "categorized" => "Categorized for you", "transfers" => "Transfers" }

  def link_to_simplefin(label, url = SIMPLEFIN_URL, **options)
    link_to url, **options, target: "_blank", rel: "noopener", class: class_names("outline-button", options[:class]) do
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

  def sync_status(access, state)
    case state
    when :pending then "Connected. Pick the accounts you spend from."
    when :revoked then "SimpleFIN stopped sharing your banks"
    when :syncing then syncing_status(access)
    when :lapsed then "Your SimpleFIN subscription ended"
    when :limited then "That's #{Simplefin::Access::TRIES_PER_DAY} tries in a day. You can sync again #{sync_again_time access.next_sync_at}"
    when :not_ready then failed_status("SimpleFIN isn't ready yet.", access)
    when :unanswered then failed_status("SimpleFIN didn't answer.", access)
    when :synced then synced_status(access)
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

  private
    def syncing_status(access)
      synced_at = access.last_synced_at

      if access.waiting?
        "SimpleFIN is still preparing your data"
      elsif synced_at
        synced_ago synced_at
      end
    end

    def synced_status(access)
      synced_at = access.last_synced_at

      if synced_at.nil?
        nil
      elsif synced_at > 1.hour.ago
        "#{synced_ago synced_at}, #{sync_result access.new_transactions_count}"
      else
        synced_ago synced_at
      end
    end

    def sync_result(count)
      if count.zero?
        "nothing new"
      else
        "#{number_with_delimiter count} new"
      end
    end

    def failed_status(problem, access)
      synced_at = access.last_synced_at

      [ problem, ("Last #{synced_ago(synced_at).downcase_first}" if synced_at) ].compact.join(" ")
    end

    def sync_again_time(time)
      day = "tomorrow " unless time.to_date == Date.current

      "#{day}at #{time.strftime("%-l:%M %p")}"
    end
end
