require "test_helper"

class Transactions::ReceiptsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as(@user)
    @row = @user.transactions.create!(name: "Red Cross", amount_in_cents: -5_000, occurred_on: "2026-05-01")
  end

  test "sends the file itself with its stored type, and nothing may keep a copy" do
    give_receipt(@row, PDF, name: "may.pdf")

    get transaction_receipt_url(@row)

    assert_response :success
    assert_equal PDF, response.body.b
    assert_equal "application/pdf", response.media_type
    assert_equal "private, no-store", response.headers["Cache-Control"]
    assert_match(/\Ainline; filename="may.pdf"/, response.headers["Content-Disposition"])
    assert_equal "nosniff", response.headers["X-Content-Type-Options"]
  end

  test "asks for a sign in" do
    give_receipt(@row)
    delete session_url

    get transaction_receipt_url(@row)

    assert_redirected_to new_session_url
    assert_not_includes response.body.b, PDF
  end

  test "another user gets nothing" do
    give_receipt(@row)
    sign_in_as(users(:two))

    get transaction_receipt_url(@row)

    assert_response :not_found
    assert_not_includes response.body.b, PDF
  end

  test "is not found without a receipt, for a deleted row, and for a file missing from disk" do
    get transaction_receipt_url(@row)
    assert_response :not_found

    receipt = give_receipt(@row)
    receipt.service.delete(receipt.key)
    get transaction_receipt_url(@row)
    assert_response :not_found

    give_receipt(@row)
    @row.discard
    get transaction_receipt_url(@row)
    assert_response :not_found
  end
end
