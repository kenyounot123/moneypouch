require "test_helper"

class CheckIns::CompletionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.utc(2027, 1, 2, 18)
    @user = users(:one)
    sign_in_as(@user)
    @user.transactions.destroy_all
    @food = categories(:food)
  end

  test "the check-in shows how much is left and offers Done" do
    add(-100, "2026-12-01", "Dinner", @food)
    add(-200, "2026-12-02", "Mystery")

    get check_in_url("2026-12")

    assert_select "[role=meter][aria-label='Looked at'][aria-valuenow='0'][aria-valuemax='1'] > div", count: 1
    assert_select "main p", text: "0 of 1 looked at"
    assert_select "form[action=?] button", check_in_completion_path("2026-12"), text: "Done"
  end

  test "Done with nothing answered wraps the month up, and pressing it again changes nothing" do
    add 500_000, "2026-12-01", "Pay"
    add(-200, "2026-12-02", "Mystery")

    2.times do
      post check_in_completion_url("2026-12")

      assert_redirected_to check_in_url("2026-12")
    end
    follow_redirect!

    assert_equal 1, @user.check_in_completions.count
    assert_select "h1", text: "December is wrapped up"
    assert_select "li", text: /Net of\s+\+\$4,998\.00/
    assert_select "li", text: "1 thing skipped, and that's fine"
    assert_select "li", text: /Still to cancel/, count: 0
    assert_select "li", text: /caught up/, count: 0
    assert_select "main p", text: "Your January check-in will be on the Overview on February 1."
    assert_select "a[href=?]", root_path, text: "Back to Overview"
    assert_select "form[action=?] button", check_in_completion_path("2026-12"), text: "Open December again"
    assert_select "[role=meter]", count: 0
  end

  test "a wrapped-up month says what is still to cancel and which account has not caught up" do
    [ "2026-10-07", "2026-11-07", "2026-12-07" ].each { |on| add(-1_799, on, "Netflix", @food) }
    @user.check_in_answers.create!(month: "2026-12-01", kind: "price_increase", name: "netflix", amount_in_cents: 1_799, to_cancel: true, answered_on: "2027-01-02")
    access = @user.create_simplefin_access!(status: :active)
    access.bank_accounts.create!(external_id: "card", name: "Apple Card", currency: "USD", status: :synced, starts_on: "2026-09-01")

    post check_in_completion_url("2026-12")
    follow_redirect!

    assert_select "li", text: "Still to cancel: Netflix, $17.99 a month"
    assert_select "li", text: "Apple Card hasn't caught up yet. Open December again when it has."
  end

  test "an older wrapped-up month promises no next check-in" do
    add(-100, "2026-11-01", "Dinner", @food)

    post check_in_completion_url("2026-11")
    follow_redirect!

    assert_select "h1", text: "November 2026 is wrapped up"
    assert_select "main p", text: /will be on the Overview/, count: 0
    assert_select "li", text: /skipped/, count: 0
  end

  test "opening the month again brings the check-in back" do
    add(-100, "2026-12-01", "Dinner", @food)
    post check_in_completion_url("2026-12")

    delete check_in_completion_url("2026-12")
    assert_redirected_to check_in_url("2026-12")
    follow_redirect!

    assert_select "h1", text: "December 2026 check-in"
    assert_empty @user.check_in_completions
  end

  test "opening again leaves another user's month done, and an unfinished month is 404" do
    users(:two).check_in_completions.create!(month: "2026-12-01")

    delete check_in_completion_url("2026-12")
    assert_equal 1, users(:two).check_in_completions.count

    post check_in_completion_url("2027-01")
    assert_response :not_found
    assert_empty @user.check_in_completions
  end

  private
    def add(cents, occurred_on, name, category = nil)
      @user.transactions.create!(name:, amount_in_cents: cents, occurred_on:, category:)
    end
end
