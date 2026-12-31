module BankAccount::Reporting
  extend ActiveSupport::Concern

  class_methods do
    def behind(month)
      last_day = month.range.end
      watched = synced.where(starts_on: ..last_day).joins(:simplefin_access).merge(Simplefin::Access.not_disconnected)
      not_heard_from = [ nil, ..last_day.end_of_day ]

      watched.where(reported_at: not_heard_from)
        .or(watched.where(balance_date: ..last_day.end_of_day))
        .or(watched.gone_quiet_in(month))
    end

    def gone_quiet_in(month)
      before = month.previous

      where(id: BankTransaction.account_ids_in(before.range))
        .where(id: BankTransaction.account_ids_in(before.previous.range))
        .where.not(id: BankTransaction.account_ids_in(month.range))
    end
  end
end
