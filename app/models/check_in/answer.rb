class CheckIn::Answer < ApplicationRecord
  belongs_to :user

  scope :about, ->(month) { where(month: month.first_day) }
  scope :about_months_before, ->(month) { where(month: ...month.first_day) }

  def self.to_cancel_by_name
    order(:answered_on, :updated_at, :id).index_by(&:name).select { |_, answer| answer.to_cancel? }
  end

  def question
    [ kind, name, amount_in_cents ]
  end

  def record(to_cancel:)
    update!(to_cancel:, answered_on: Date.current)
  end
end
