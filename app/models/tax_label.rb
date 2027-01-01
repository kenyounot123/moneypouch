class TaxLabel < ApplicationRecord
  STARTERS = [ "Donations", "Medical", "Side work" ]

  belongs_to :user

  normalizes :name, with: ->(name) { name.squish }

  scope :alphabetically, -> { order(Arel.sql("lower(name)")) }

  validate :name_has_a_letter_or_number
  validate :name_is_not_taken

  class << self
    def add_starters
      STARTERS.each { |name| create!(name:) }
    end

    def no_match_message(word)
      "No tax label matches “#{word}”."
    end

    def closest_to(word)
      key = Transaction::Query.squash(word)

      if key.present?
        labels = all.to_a
        starting = labels.select { |label| label.key.start_with?(key) }
        labels.find { |label| label.key == key } || (starting.first if starting.one?)
      end
    end
  end

  def key
    Transaction::Query.squash(name.to_s)
  end

  def revise(attributes)
    Transaction.broadcasting_once_for(user) { update(attributes) }
  rescue ActiveRecord::RecordNotUnique
    errors.add(:base, taken_message(name))
    false
  end

  private
    def name_has_a_letter_or_number
      if key.empty?
        errors.add(:base, "A tax label needs a letter or a number.")
      end
    end

    def name_is_not_taken
      taken = TaxLabel.where(user_id:).where.not(id:).find { |label| label.key == key }

      if taken
        errors.add(:base, taken_message(taken.name))
      end
    end

    def taken_message(taken_name)
      "#{taken_name} is already a tax label."
    end
end
