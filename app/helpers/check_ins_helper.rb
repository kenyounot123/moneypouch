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

  private
    def more_or_less(difference)
      "#{money(difference.abs, whole: true)} #{difference.positive? ? "more" : "less"}"
    end
end
