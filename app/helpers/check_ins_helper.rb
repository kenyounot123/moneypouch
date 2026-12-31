module CheckInsHelper
  FLATTENS_THE_REST = 3

  Bars = Data.define(:top, :cut) do
    def self.for(lines)
      largest, next_largest = lines.sort_by { |line| -line.peak }.first(2)

      if next_largest && largest.peak > next_largest.peak * FLATTENS_THE_REST
        new(top: next_largest.peak * 5 / 4, cut: largest)
      else
        new(top: largest&.peak, cut: nil)
      end
    end

    def percent(cents, line)
      full = line == cut ? line.peak : top

      (cents * 100.0 / full).round(1)
    end
  end

  def check_in_month(month)
    if month.first_day.year == month.today.year
      month_name month
    else
      month_title month
    end
  end

  def wrapped_up_month(month)
    if month.next.current?
      month_name month
    else
      check_in_month month
    end
  end

  def worth_a_look_sentence(count)
    if count.zero?
      "Nothing left to look at."
    else
      "#{pluralize count, "thing"} worth a look."
    end
  end

  def still_to_cancel_sentence(charges)
    "Still to cancel: #{charges.map(&:name).to_sentence}, #{money charges.sum(&:amount_in_cents)} a month"
  end

  def catching_up_sentence(bank_accounts, month)
    names = bank_accounts.map(&:full_name).to_sentence

    if bank_accounts.one?
      "#{names} hasn't caught up yet. Open #{month_name month} again when it has."
    else
      "#{names} haven't caught up yet. Open #{month_name month} again when they have."
    end
  end

  def next_check_in_sentence(month)
    "Your #{month_name month.next} check-in will be on the Overview on #{month.next.range.end.tomorrow.strftime("%B %-d")}."
  end

  def usual_sentence(check_in)
    difference = check_in.difference

    if difference.nil?
      "It takes two earlier months to know what's usual."
    elsif CheckIn.about_usual?(difference)
      "That's about what you usually spend."
    else
      category = check_in.mostly

      "That's #{more_or_less difference} than you usually spend#{", mostly #{category.name}" if category}."
    end
  end

  def against_usual(line)
    if line.usual.nil?
      "No usual yet"
    elsif CheckIn.about_usual?(line.difference)
      "About usual"
    else
      more_or_less line.difference
    end
  end

  def against_usual_color(line)
    if line.usual && !CheckIn.about_usual?(line.difference) && line.difference.negative?
      "text-success"
    else
      "text-tertiary"
    end
  end

  def coming_up_heading(month)
    if month.next.current?
      "Coming up in #{month_name month.next}"
    else
      "Expected in #{month_name month.next}"
    end
  end

  def finding_title(finding)
    case finding.kind
    when "charged_again" then "#{finding.name} charged you again"
    when "new_monthly_charge" then "#{finding.name} looks monthly"
    when "price_increase" then "#{finding.name} went up"
    when "large_purchase" then "#{finding.name} was a big one"
    end
  end

  def finding_detail(finding)
    case finding.kind
    when "charged_again"
      "You meant to cancel it."
    when "new_monthly_charge"
      "#{money finding.amount_in_cents} three months in a row, starting in #{finding.since.strftime("%B")}."
    when "price_increase"
      "#{money finding.previous_amount_in_cents} to #{money finding.amount_in_cents}, or #{money finding.rise_in_cents * 12} more a year."
    when "large_purchase"
      "#{money finding.amount_in_cents}. #{usually_spent_on finding}"
    end
  end

  def answer_label(answer)
    if answer.to_cancel?
      "On your cancel list"
    else
      "Got it"
    end
  end

  def needing_category_heading(count)
    case count
    when 0 then "Everything has a category"
    when 1 then "1 transaction needs a category"
    else "#{number_with_delimiter count} transactions need a category"
    end
  end

  private
    def usually_spent_on(finding)
      if finding.usual.positive?
        "#{finding.category.name} is usually about #{money finding.usual, whole: true} a month."
      else
        "You don't usually spend on #{finding.category.name}."
      end
    end

    def more_or_less(difference)
      "#{money(difference.abs, whole: true)} #{difference.positive? ? "more" : "less"}"
    end
end
