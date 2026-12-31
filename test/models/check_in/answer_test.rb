require "test_helper"

class CheckIn::AnswerTest < ActiveSupport::TestCase
  setup do
    @user = users(:one)
  end

  test "the database takes only the first of a month, a known kind and a positive amount" do
    assert_raises(ActiveRecord::StatementInvalid) { answer(month: "2026-12-02") }
    assert_raises(ActiveRecord::StatementInvalid) { answer(kind: "something_else") }
    assert_raises(ActiveRecord::StatementInvalid) { answer(amount_in_cents: 0) }
  end

  test "the database never puts a large purchase on the cancel list" do
    assert_raises(ActiveRecord::StatementInvalid) { answer(kind: "large_purchase", to_cancel: true) }
    assert answer(kind: "large_purchase").persisted?
  end

  test "the database keeps one answer per finding, and asks again when the amount changes" do
    answer

    assert_raises(ActiveRecord::RecordNotUnique) { answer }
    assert answer(amount_in_cents: 1_899).persisted?
  end

  test "a name is on the cancel list while its latest answer says so" do
    answer(name: "netflix", to_cancel: true, answered_on: "2027-01-10")
    answer(name: "gym", to_cancel: true, answered_on: "2027-01-10")
    answer(name: "gym", kind: "charged_again", month: "2027-01-01", answered_on: "2027-02-10")

    assert_equal [ "netflix" ], @user.check_in_answers.to_cancel_by_name.keys
  end

  private
    def answer(month: "2026-12-01", kind: "price_increase", name: "netflix", amount_in_cents: 1_799, to_cancel: false, answered_on: "2027-01-02")
      @user.check_in_answers.create!(month:, kind:, name:, amount_in_cents:, to_cancel:, answered_on:)
    end
end
