class Simplefin::Sync < ApplicationRecord
  STALE_AFTER = 15.minutes
  RETRY_WAITS = [ 30.seconds, 1.minute, 2.minutes, 4.minutes ].freeze
  UNANSWERED_FAILURES = %w[ unavailable abandoned ].freeze

  belongs_to :access
  has_many :bank_transactions, foreign_key: :simplefin_sync_id, inverse_of: :simplefin_sync, dependent: :destroy

  scope :running, -> { where(finished_at: nil) }
  scope :underway, -> { running.recent(STALE_AFTER) }
  scope :finished, -> { where.not(finished_at: nil) }
  scope :succeeded, -> { finished.where(failure: nil) }
  scope :answered, -> { finished.where(failure: [ nil, "lapsed", "revoked" ]) }
  scope :recent, ->(within) { where(created_at: within.ago..) }
  scope :unreviewed, -> { finished.where(reviewed_at: nil) }

  def self.attempts_count
    sum(:attempts)
  end

  def self.added_transactions
    Transaction.kept.behind(BankTransaction.unmatched.where(simplefin_sync_id: select(:id)))
  end

  def self.abandon_stale
    running.where(created_at: ...STALE_AFTER.ago).find_each(&:abandon)
  end

  def run_later
    Simplefin::SyncJob.perform_later(self)
  end

  def run_now
    return if finished?

    Time.use_zone(access.time_zone) do
      Transaction.broadcasting_once_for(access.user) { fetch }
    end
  end

  def rule_book
    @rule_book ||= Rule::Book.new(access.user)
  end

  def abandon
    finish("abandoned")
  end

  def finished?
    finished_at.present?
  end

  def lapsed?
    failure == "lapsed"
  end

  def waiting?
    !finished? && attempts > 1
  end

  def not_ready?
    failure == "not_ready"
  end

  def unanswered?
    UNANSWERED_FAILURES.include?(failure)
  end

  private
    def fetch
      simplefin_accounts = access.client.accounts(since: access.history_start)

      finish do
        access.update_accounts(simplefin_accounts) do |bank_account, simplefin_account|
          bank_account.add_transactions(simplefin_account.transactions, sync: self)
        end
      end
    rescue Simplefin::PaymentRequired
      finish("lapsed")
    rescue Simplefin::AccessRevoked, ActiveRecord::Encryption::Errors::Decryption
      finish("revoked") { access.revoke }
    rescue Simplefin::NotReady
      try_again_later
    rescue Simplefin::Unavailable
      finish("unavailable")
    end

    def try_again_later
      wait = RETRY_WAITS[attempts - 1]

      if wait && access.syncable?
        with_lock { increment!(:attempts) unless finished? }
        Simplefin::SyncJob.set(wait:).perform_later(self) if waiting?
      else
        finish("not_ready")
      end
    end

    def finish(failure = nil)
      with_lock do
        unless finished?
          yield if block_given?
          update!(finished_at: Time.current, failure:)
        end
      end
    end
end
