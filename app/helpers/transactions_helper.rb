module TransactionsHelper
  TOKEN_STYLES = {
    category: "bg-level-3 text-category",
    date: "bg-level-3 text-date",
    amount: "bg-level-3 text-amount",
    status: "bg-highlight/40 text-primary",
    account: "bg-level-3 text-primary",
    tax_label: "bg-level-3 text-primary",
    text: "bg-level-3 text-primary"
  }

  def token_style(part)
    class_names(TOKEN_STYLES.fetch(part.kind), "underline decoration-(--text-color-danger) decoration-wavy underline-offset-3" => part.problem)
  end

  def search_path(query, month, sort)
    transactions_path(q: query.presence, month: month_param(month), **sort.params)
  end

  def month_step_path(query, month, sort)
    if query.month
      transactions_path(q: query.with_month(month), **sort.params)
    else
      search_path(query.to_s, month, sort)
    end
  end

  def sort_label(key)
    key.humanize
  end

  def sort_direction_icon(sort, **options)
    icon_tag "arrow-up", class: class_names("size-3", { "rotate-180" => !sort.ascending? }, options[:class])
  end

  def sort_header(key, sort:, query:, month:, **options)
    current = sort.key == key

    tag.p role: "columnheader", aria: { sort: (sort.ascending? ? "ascending" : "descending" if current) }, class: options[:class] do
      link_to search_path(query.to_s, month, sort.toggle(key)), title: "Sort by #{sort_label(key).downcase}",
        class: class_names("group inline-flex items-center gap-1 hover:text-primary", "font-medium text-primary" => current) do
        safe_join [ sort_label(key), (current ? sort_direction_icon(sort) : icon_tag("sort", class: "size-3 opacity-50 group-hover:opacity-100")) ]
      end
    end
  end

  def pivot_label(label, token, title:, pivot:)
    if pivot
      tag.span label, title:, data: { action: "click->search#pivot", search_token_param: token }, class: "@xl:cursor-pointer @xl:hover:underline"
    else
      label
    end
  end

  def search_categories(categories, counts)
    categories.map { |category| { name: category.name, token: Transaction::Query.category_token(category), count: counts.fetch(category.id, 0) } }.to_json
  end

  def search_accounts(bank_accounts)
    bank_accounts.map { |account| { name: account.full_name, token: Transaction::Query.account_token(account) } }.to_json
  end

  def search_tax_labels(tax_labels)
    tax_labels.map { |tax_label| { name: tax_label.name, token: Transaction::Query.tax_label_token(tax_label) } }.to_json
  end

  def amount_color(transaction)
    if transaction.counted?
      money_color(transaction.amount_in_cents)
    else
      "text-tertiary"
    end
  end

  def categorization_label(transaction)
    if transaction.transfer? && transaction.paired?
      "Transfer #{transaction.money_in? ? "from" : "to"} #{transaction.paired_account_name}"
    else
      category_field_value(transaction) || "Uncategorized"
    end
  end

  def category_field_value(transaction)
    if transaction.transfer?
      "Transfer"
    else
      transaction.category&.name
    end
  end

  def picker_categories(categories)
    categories.map { |category| [ category.name, category.income? ] }.to_json
  end

  def tax_tag(transaction, **options)
    quiet_tag "Taxes: #{transaction.tax_label.name}", **options
  end

  def tax_choice(transaction)
    if transaction.left_out_of_taxes?
      ""
    else
      transaction.tax_label_id
    end
  end

  def tax_field_options(transaction, tax_labels)
    options = [
      [ "Not answered", "unanswered", { data: { clears: true } } ],
      *tax_labels.map { |tax_label| [ tax_label.name, tax_label.id ] },
      [ "Not for taxes", "" ]
    ]
    options_for_select(options, tax_choice(transaction) || "unanswered")
  end

  def row_marker(label)
    tag.div class: "size-1.5 rounded-[1px] bg-highlight", role: "img", aria: { label: }
  end

  def excluded_tag(**options)
    quiet_tag "Excluded", **options
  end

  def quiet_tag(label, **options)
    tag.span label, class: [ "shrink-0 rounded-[4px] bg-level-3 px-1.5 py-px text-xs text-tertiary", options[:class] ]
  end

  def exclusion_button(transaction, icon: false, **options)
    if transaction.excluded_by_category?
      return
    end

    label = transaction.excluded? ? "Include" : "Exclude"
    path = transaction_exclusion_path(transaction)
    method = transaction.excluded? ? :delete : :post

    if icon
      icon_button_to label, label.downcase.to_sym, path, method:, **options
    else
      button_to label, path, method:, **options
    end
  end

  def icon_button_to(label, icon, url, **options)
    button_to url, aria: { label: }, title: label, class: "flex icon-button", **options do
      icon_tag(icon)
    end
  end

  def categorization_chip(categorization)
    if categorization.transfer?
      tag.span safe_join([ icon_tag("transfer", class: "size-3"), "Transfer" ]),
        class: "inline-flex shrink-0 items-center gap-1.25 rounded-[4px] border border-secondary px-1.75 py-px text-sm font-medium text-tertiary"
    else
      tag.span categorization.category.name,
        class: "inline-block rounded-[4px] border border-secondary bg-level-3 px-1.75 py-px text-sm font-medium text-primary"
    end
  end

  def offering_rule?(transaction)
    flash[:categorized_id] == transaction.id && transaction.offers_rule?
  end

  def rule_reach(transaction)
    waiting = transaction.waiting_namesake_count

    if waiting.zero?
      "Applies to future syncs."
    else
      "#{waiting} more waiting now, plus future syncs."
    end
  end

  def short_date(date)
    if date.year == Date.current.year
      date.strftime("%b %-d")
    else
      date.strftime("%b %-d, %Y")
    end
  end

  def day_heading(date)
    date.strftime("%a, %b %-d")
  end

  def month_title(month)
    month.first_day.strftime("%B %Y")
  end

  def short_month_title(month)
    month.first_day.strftime("%b %Y")
  end

  def month_name(month)
    month.first_day.strftime("%B")
  end

  def month_param(month)
    month.first_day.strftime("%Y-%m")
  end

  def month_abbreviation(month)
    month.first_day.strftime("%b")
  end

  def relative_date(date)
    case date
    when Date.current then "Today"
    when Date.yesterday then "Yesterday"
    else short_date(date)
    end
  end

  def shortcut(key)
    if mac?
      "⌘#{key}"
    else
      "Ctrl #{key}"
    end
  end

  def mac?
    request.user_agent.to_s.include?("Macintosh")
  end
end
