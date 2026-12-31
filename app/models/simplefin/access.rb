class Simplefin::Access < ApplicationRecord
  SIMPLEFIN_DAYS_WITH_TODAY = 90
  DAYS_BEFORE_TODAY = SIMPLEFIN_DAYS_WITH_TODAY - 1
  HISTORIES = { "today" => 0, "90_days" => DAYS_BEFORE_TODAY }.freeze
  TRIES_PER_DAY = 20
  SYNC_EVERY = 23.hours

  belongs_to :user
  has_many :bank_accounts, foreign_key: :simplefin_access_id, inverse_of: :simplefin_access, dependent: :destroy
  has_many :syncs, dependent: :destroy

  encrypts :access_url

  enum :status, %w[ pending active revoked disconnected ].index_by(&:itself)

  delegate :time_zone, to: :user

  scope :due, -> { active.where.not(id: joins(:syncs).merge(Simplefin::Sync.recent(SYNC_EVERY))) }

  def self.sync_due
    Simplefin::Sync.abandon_stale
    due.find_each(&:sync_later)
  end

  def connect(setup_token)
    update!(access_url: Simplefin::Client.claim(setup_token), status: :pending)
    list_accounts
  end

  def activate(account_ids:, history:)
    starts_on = Date.current - HISTORIES.fetch(history)

    transaction do
      update!(status: :active)
      pickable = pickable_accounts
      pickable.where(id: Array(account_ids)).each { |bank_account| bank_account.start_syncing(from: starts_on) }
      pickable.where.not(id: Array(account_ids)).each(&:skip)
    end

    sync_later
  end

  def sync_later
    if syncable?
      syncs.abandon_stale
      syncs.create!.tap(&:run_later)
    end
  rescue ActiveRecord::RecordNotUnique
    syncs.running.take
  end

  def update_accounts(simplefin_accounts)
    bank_accounts.freshest(simplefin_accounts).each do |simplefin_account|
      bank_account = bank_accounts.refresh(simplefin_account)
      yield bank_account, simplefin_account if block_given?
    end

    bank_accounts.note_report(simplefin_accounts)
  end

  def revoke
    update!(status: :revoked, access_url: nil)
  end

  def disconnect
    transaction do
      syncs.running.each(&:abandon)
      update!(access_url: nil, status: :disconnected)
    end
  end

  def client
    Simplefin::Client.new(access_url)
  end

  def history_start
    earliest = bank_accounts.synced.minimum(:starts_on) || Date.current
    [ earliest, longest_history_start ].max.beginning_of_day
  end

  def longest_history_start
    Date.current - DAYS_BEFORE_TODAY
  end

  def lapsed?
    syncs.answered.last&.lapsed?
  end

  def syncing?
    syncs.underway.exists?
  end

  def waiting?
    syncs.underway.any?(&:waiting?)
  end

  def syncable?
    syncs.recent(1.day).attempts_count < TRIES_PER_DAY
  end

  def sync_state
    case status
    when "disconnected" then :disconnected
    when "pending" then :pending
    when "revoked" then :revoked
    else connected_sync_state
    end
  end

  def next_sync_at
    unless syncable?
      tries = 0
      last_to_expire = syncs.recent(1.day).order(created_at: :desc).find { |sync| (tries += sync.attempts) >= TRIES_PER_DAY }
      last_to_expire.created_at + 1.day
    end
  end

  def new_transactions_count
    syncs.where(id: syncs.succeeded.last&.id).added_transactions.count
  end

  def review
    Simplefin::Review.new(syncs, duplicates: user.possible_duplicates)
  end

  def last_synced_at
    syncs.succeeded.maximum(:finished_at)
  end

  def visible_accounts
    if revoked?
      bank_accounts.synced.order(:id)
    else
      bank_accounts.synced.order(:id) + (bank_accounts.pending.order(:id) - replacements)
    end
  end

  def stopped_accounts
    pickable_accounts.skipped
  end

  def missing_accounts
    if active?
      bank_accounts.missing.order(:id)
    else
      bank_accounts.none
    end
  end

  def replacements
    bank_accounts.missing.filter_map(&:replacement)
  end

  def possibly_renamed_accounts
    bank_accounts.missing.reject(&:replacement).flat_map { |bank_account| bank_account.replacement_choices.pending }.uniq
  end

  def pickable_accounts
    bank_accounts.where.not(id: replacements + possibly_renamed_accounts).order(:id)
  end

  private
    def connected_sync_state
      if syncing?
        :syncing
      elsif lapsed?
        :lapsed
      elsif !syncable?
        :limited
      elsif not_ready?
        :not_ready
      elsif unanswered?
        :unanswered
      else
        :synced
      end
    end

    def not_ready?
      syncs.finished.last&.not_ready?
    end

    def unanswered?
      syncs.finished.last&.unanswered?
    end

    def list_accounts
      simplefin_accounts = client.accounts(balances_only: true)

      transaction { update_accounts(simplefin_accounts) }
    rescue Simplefin::Unavailable, Simplefin::PaymentRequired => error
      Rails.logger.warn "SimpleFIN access #{id} could not list accounts: #{error.class}"
    end
end
