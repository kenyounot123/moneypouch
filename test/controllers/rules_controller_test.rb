require "test_helper"

class RulesControllerTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.utc(2026, 10, 6, 18)
    sign_in_as(users(:one))
    @access = activate(connect_simplefin)
    added_by_bank(-13_550).categorize(Transaction::Categorization.new(category: categories(:food)))
    added_by_bank(-13_550).make_rule
    @rule = Rule.sole
    @groceries = users(:one).categories.create!(name: "Groceries")
  end

  test "lists only my rules by name, ignoring case, with the transactions from the bank under each name" do
    users(:one).rules.create!(name: "apple stand", name_key: "apple stand", category: @groceries)
    users(:one).rules.create!(name: "Zoo", name_key: "zoo", transfer: true)
    users(:two).rules.create!(name: "Not mine", name_key: "not mine", transfer: true)

    get rules_url

    assert_response :success
    assert_select "h1", text: "Rules"
    assert_select "aside a[aria-current=page]", text: "Rules", count: 1
    assert_select "h2", text: "How a rule works"
    assert_equal [ "“apple stand” Groceries 0 with this name Forget", "“Grocery store” Food 4 with this name Forget", "“Zoo” Transfer 0 with this name Forget" ],
      css_select("main li[id^=rule_]").map { _1.text.squish }
  end

  test "each rule's category is a button that opens the picker on that rule" do
    get rules_url

    assert_select "[data-controller=category-picker][data-category-picker-categories-value=?]", [ [ "Food", false ], [ "Groceries", false ], [ "Income", true ] ].to_json
    assert_select "li#rule_#{@rule.id} [data-category-picker-target=category] button[data-action='category-picker#open']" do |buttons|
      assert_equal rule_path(@rule), buttons.first["data-category-picker-url-param"]
      assert_equal "Food", buttons.first["data-category-picker-category-param"]
      assert_equal "false", buttons.first["data-category-picker-money-in-param"]
      assert_equal "Food, category for “Grocery store”", buttons.first["aria-label"]
    end
  end

  test "a rule changed in the last minute is marked" do
    get rules_url
    assert_select "li#rule_#{@rule.id}[data-just-made]"

    travel 2.minutes
    get rules_url
    assert_select "li#rule_#{@rule.id}[data-just-made]", count: 0
  end

  test "picking another category changes the rule and leaves the transactions it already filled" do
    choose "Groceries", headers: { "HTTP_REFERER" => rules_url }

    assert_redirected_to rules_url
    assert_equal @groceries, @rule.reload.category
    assert_equal [ "Food", "Food" ], [ added_by_bank(-13_550), added_by_bank(-13_000) ].map { _1.category.name }
  end

  test "changing a rule fills the same-name transactions that still need a category" do
    added_by_bank(-13_000).categorize(Transaction::Categorization.none)

    choose "Groceries"

    assert_equal [ "Food", "Groceries" ], [ added_by_bank(-13_550), added_by_bank(-13_000) ].map { _1.category.name }
  end

  test "a new name makes the category" do
    assert_difference -> { users(:one).categories.count }, 1 do
      choose "  Corner   shop "
    end

    assert_redirected_to rules_url
    assert_equal [ "Corner shop", false ], [ @rule.reload.category.name, @rule.category.income? ]
  end

  test "a new name on an income rule makes an income category" do
    choose "Income"
    choose "Side job"

    assert_predicate @rule.reload.category, :income?
  end

  test "picking Transfer makes the rule mark a transfer" do
    patch rule_url(@rule), params: { categorization: { category: "Transfer", transfer: "1" } }

    assert_equal [ true, nil ], [ @rule.reload.transfer?, @rule.category ]
    follow_redirect!
    assert_select "li#rule_#{@rule.id} button[data-category-picker-category-param=Transfer] .icon--transfer"
  end

  test "the next sync brings transactions in by the changed rule" do
    choose "Groceries"
    report = simplefin_report
    rows = demo_account(report, "Demo Savings")["transactions"]
    rows << rows[2].merge("id" => "next-week", "amount" => "-99.00")

    sync_again(@access, report:)

    assert_equal "Groceries", added_by_bank(-9_900).category.name
  end

  test "a blank pick leaves the rule as it was and says why" do
    choose "  "

    assert_redirected_to rules_url
    follow_redirect!
    assert_select "#alert", text: "A rule needs a category or Transfer. To stop using it, choose Forget."
    assert_equal categories(:food), @rule.reload.category
  end

  test "another user's rule cannot be changed" do
    sign_in_as(users(:two))

    choose "Mine now"

    assert_response :not_found
    assert_equal categories(:food), @rule.reload.category
    assert_empty users(:two).categories.where(name: "Mine now")
  end

  test "Forget asks first, in words that say what stays" do
    get rules_url

    assert_select "li#rule_#{@rule.id} form[action=?][data-turbo-confirm=?] button", rule_path(@rule),
      "Forget the rule for “Grocery store”? Transactions already there keep their category. New ones won't get it.", text: "Forget"
  end

  test "Forget deletes the rule and leaves the transactions it filled" do
    delete rule_url(@rule)

    assert_redirected_to rules_url
    assert_equal 0, Rule.count
    assert_equal [ "Food", "Food" ], [ added_by_bank(-13_550), added_by_bank(-13_000) ].map { _1.category.name }
  end

  test "Forget goes back to the page it came from" do
    delete rule_url(@rule), headers: { "HTTP_REFERER" => simplefin_review_url }

    assert_redirected_to simplefin_review_url
    assert_not Rule.exists?(@rule.id)
  end

  test "another user's rule cannot be forgotten" do
    sign_in_as(users(:two))

    delete rule_url(@rule)

    assert_response :not_found
    assert_equal 1, Rule.count
  end

  test "with no rules it says how to make one" do
    @rule.destroy

    get rules_url

    assert_select "main p", text: "No rules yet."
    assert_select "main p", text: "Give a transaction from your bank a category, then choose Make a rule."
    assert_select "main a", text: "Connect your bank", count: 0
    assert_select "main li[id^=rule_]", count: 0
  end

  test "with no rules and no bank it offers to connect one" do
    sign_in_as(users(:two))

    get rules_url

    assert_select "main p", text: "No rules yet."
    assert_select "main a[href=?]", settings_path, text: "Connect your bank"
  end

  test "the list reads the database the same number of times however many rules it shows" do
    get rules_url
    one = count_queries { get rules_url }
    5.times { |index| users(:one).rules.create!(name: "Shop #{index}", name_key: "shop #{"a" * index.succ}", category: @groceries) }

    assert_equal one, count_queries { get rules_url }
    assert_select "main li[id^=rule_]", 6
  end

  private
    def choose(category, headers: {})
      patch rule_url(@rule), params: { categorization: { category:, transfer: "0" } }, headers:
    end

    def added_by_bank(cents)
      Transaction.find(BankTransaction.unmatched.find_by!(amount_in_cents: cents).transaction_id)
    end
end
