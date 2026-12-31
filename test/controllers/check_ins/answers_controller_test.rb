require "test_helper"

class CheckIns::AnswersControllerTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.utc(2027, 1, 2, 18)
    @user = users(:one)
    sign_in_as(@user)
    @user.transactions.destroy_all
  end

  test "keeps an answer on the page with Undo, and tags a charge to cancel in Coming up" do
    [ "2026-09-07", "2026-10-07", "2026-11-07", "2026-12-07" ].each { |on| add(-1_549, on, "Netflix") }
    @user.check_in_answers.create!(month: "2026-11-01", kind: "price_increase", name: "netflix", amount_in_cents: 1_549, to_cancel: true, answered_on: "2026-12-02")

    get check_in_url("2026-12")

    assert_select "section[aria-labelledby=worth-a-look-heading] p", text: "Netflix charged you again"
    assert_select "section[aria-labelledby=worth-a-look-heading] p", text: "You meant to cancel it."
    assert_select "section[aria-labelledby=coming-up-heading] li span", text: "To cancel"

    post check_in_answers_url("2026-12"), params: { answer: { kind: "charged_again", name: "netflix", amount_in_cents: "1549", to_cancel: "false" } }
    assert_redirected_to check_in_url("2026-12")
    follow_redirect!

    assert_select "section[aria-labelledby=worth-a-look-heading] p", text: "Got it"
    assert_select "section[aria-labelledby=worth-a-look-heading] button", text: "Undo"
    assert_select "section[aria-labelledby=coming-up-heading] li span", text: "To cancel", count: 0

    delete check_in_answer_url("2026-12", @user.check_in_answers.about(Period.month("2026-12", today: Date.current)).sole)
    assert_redirected_to check_in_url("2026-12")
    follow_redirect!

    assert_select "section[aria-labelledby=worth-a-look-heading] button", text: "Undo", count: 0
    assert_select "section[aria-labelledby=coming-up-heading] li span", text: "To cancel"
  end

  test "answers 404 for another user's answer and for a month that is not over" do
    theirs = users(:two).check_in_answers.create!(month: "2026-12-01", kind: "large_purchase", name: "vet", amount_in_cents: 1, answered_on: "2027-01-02")

    delete check_in_answer_url("2026-12", theirs)
    assert_response :not_found
    assert CheckIn::Answer.exists?(theirs.id)

    post check_in_answers_url("2027-01"), params: { answer: { kind: "large_purchase", name: "vet", amount_in_cents: "1", to_cancel: "false" } }
    assert_response :not_found
  end

  private
    def add(cents, occurred_on, name)
      @user.transactions.create!(name:, amount_in_cents: cents, occurred_on:)
    end
end
