class User < ApplicationRecord
  include Sandbox, SampleTransactions

  has_secure_password reset_token: { expires_in: 1.day }

  MODES = %w[ light dark ]
  THEMES = %w[ pouch graphite moss tide ember rose plum ]

  validates :username, presence: true, uniqueness: true
  validates :mode, inclusion: { in: MODES }
  validates :theme, inclusion: { in: THEMES }

  has_many :sessions, dependent: :destroy
  has_one :simplefin_access, class_name: "Simplefin::Access", dependent: :destroy
  has_many :bank_accounts, dependent: :destroy
  has_many :bank_transactions, through: :bank_accounts
  before_destroy :delete_transactions_including_deleted
  has_many :transactions, -> { kept }
  has_many :categories, dependent: :destroy
  has_many :tax_labels, dependent: :destroy
  has_many :rules, dependent: :destroy
  has_many :imports, dependent: :destroy
  has_many :check_in_answers, class_name: "CheckIn::Answer", dependent: :delete_all
  has_many :check_in_completions, class_name: "CheckIn::Completion", dependent: :delete_all

  attribute :seen_version, default: -> { Release.current_version }

  after_create :create_income_category, :create_starter_tax_labels

  class << self
    def owner
      lasting.order(:created_at, :id).first
    end

    def registration_open?
      if Rails.configuration.x.demo
        false
      else
        owner.nil? || owner.registration_open?
      end
    end
  end

  def excludes_category_named?(name)
    categories.any? { |category| category.excluded? && category.named?(name) }
  end

  def owner?
    self == User.owner
  end

  def open_registration(open)
    update!(registration_open: open)
  end

  def reset_password(password, password_confirmation)
    if password.blank?
      errors.add(:password, :blank)
      false
    elsif update(password:, password_confirmation:)
      sessions.destroy_all
      true
    else
      false
    end
  end

  def connect_simplefin(setup_token)
    (simplefin_access || build_simplefin_access).tap do |access|
      access.connect(setup_token)
    end
  end

  def sync_state
    if simplefin_access
      simplefin_access.sync_state
    else
      :disconnected
    end
  end

  def start_import(file)
    import = imports.new(file:)

    if import.valid?
      transaction do
        imports.drafts.destroy_all
        import.save!
      end
    end

    import
  end

  def adopt_time_zone(name)
    zone = ActiveSupport::TimeZone[name.to_s]

    if zone
      update!(time_zone: zone.name)
    end
  end

  def visit_from(origin)
    update!(origin:) unless self.origin == origin
  end

  def choose_mode(mode)
    update!(mode:)
  end

  def choose_theme(theme)
    update!(theme:)
  end

  def use_single_key_shortcuts(on)
    update!(single_key_shortcuts: on)
  end

  def get_started
    GetStarted.new(self)
  end

  def hide_get_started
    update!(get_started_hidden: true)
  end

  def added_a_transaction?
    transactions.exists?
  end

  def categorized_a_transaction?
    transactions.categorized.exists?
  end

  def brought_in_history?
    imports.completed.exists? || bank_accounts.synced.exists?
  end

  def unseen_releases
    Release.newer_than(seen_version)
  end

  def see_releases
    update!(seen_version: Release.current_version)
  end

  def income_category
    categories.default_income.first
  end

  def latest_import
    imports.completed.order(:completed_at).last
  end

  def remember(name, categorization)
    remember_once(name, categorization)
  rescue ActiveRecord::RecordNotUnique
    remember_once(name, categorization)
  end

  def remembers?(name, categorization)
    rules.find_by(name_key: name.key)&.categorization == categorization
  end

  def imported_already(rows)
    Transaction.where(user: self).already_here(rows)
  end

  def transactions_named(name_key)
    transactions.behind(bank_transactions.unmatched.where(name_key:))
  end

  def rule_for(name)
    rules.find { |rule| rule.matches?(name) }
  end

  def possible_duplicates(through: nil)
    Transaction::Duplicates.new(self, through:)
  end

  def merge_duplicate(transaction_id, bank_transaction_ids)
    answer_duplicate(transaction_id, bank_transaction_ids, &:merge)
  end

  def keep_both(transaction_id, bank_transaction_ids)
    answer_duplicate(transaction_id, bank_transaction_ids, &:keep_both)
  end

  private
    def answer_duplicate(transaction_id, bank_transaction_ids)
      Transaction.broadcasting_once_for(self) do
        with_lock do
          duplicate = possible_duplicates.between(transaction_id, bank_transaction_ids)

          if duplicate
            yield duplicate
          end
        end
      end
    end

    def delete_transactions_including_deleted
      Transaction.where(user: self).delete_all
    end

    def create_income_category
      categories.create!(name: Category::INCOME, income: true)
    end

    def create_starter_tax_labels
      tax_labels.add_starters
    end

    def remember_once(name, categorization)
      rule = rules.find_or_initialize_by(name_key: name.key)
      rule.assign_attributes(name: name.to_s, categorization:)
      rule.save_and_apply
    end
end
