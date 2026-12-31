module BankAccount::Reporting
  extend ActiveSupport::Concern

  class_methods do
    def behind(month)
      month_end = month.range.end.end_of_day
      watched = synced.where(starts_on: ..month.range.end).joins(:simplefin_access).merge(Simplefin::Access.not_disconnected)

      watched.where(reported_at: [ nil, ..month_end ])
        .or(watched.where(balance_date: ..month_end))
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
