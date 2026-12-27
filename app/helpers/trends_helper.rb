module TrendsHelper
  NOTE_COLORS = { good: "text-success", neutral: "text-primary" }

  def month_readout(month)
    "#{month_abbreviation month.month}#{" (present)" if month.partial?} · income #{money(month.income, whole: true)} · spent #{money(month.spent, whole: true)}"
  end

  def usual_day(charge)
    "Usually on the #{charge.day.ordinalize}"
  end

  def charge_detail(charge)
    [ usual_day(charge),
      ("was #{money charge.previous_amount}" if charge.previous_amount) ].compact.join(" · ")
  end

  def income_rhythm(source)
    "Usually arrives on the #{source.days.map(&:ordinalize).to_sentence}" if source.days.any?
  end

  def note_color(note)
    NOTE_COLORS.fetch(note.tone)
  end
end
