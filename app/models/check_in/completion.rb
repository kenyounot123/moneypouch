class CheckIn::Completion < ApplicationRecord
  belongs_to :user

  scope :about, ->(month) { where(month: month.first_day) }
end
