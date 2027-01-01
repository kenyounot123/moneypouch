require "test_helper"

class Transactions::ReceiptsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:one)
    sign_in_as(@user)
    @row = @user.transactions.create!(name: "Red Cross", amount_in_cents: -5_000, occurred_on: "2026-05-01")
  end

  test "adds a photo from the sheet, replaces it and removes it, leaving one file and then none" do
    patch transaction_receipt_url(@row), params: { receipt: { file: upload("first.jpg", JPEG) } }, headers: { "Turbo-Frame" => "sheet" }

    assert_response :success
    assert_equal "text/vnd.turbo-stream.html", response.media_type
    assert_select "turbo-stream[action=replace][target=?]", dom_id(@row, :receipt) do
      assert_select "a[href=?][target=_blank]", transaction_receipt_path(@row), text: "Open"
      assert_select "input[type=file][aria-label=?]", "Replace receipt"
      assert_select "button", text: "Remove"
    end
    first = Transaction.find(@row.id).receipt.blob

    perform_enqueued_jobs { patch transaction_receipt_url(@row), params: { receipt: { file: upload("second.pdf", PDF) } } }

    second = Transaction.find(@row.id).receipt.blob
    assert_equal [ "application/pdf", [ second.key ] ], [ second.content_type, stored_keys ]
    assert_not ActiveStorage::Blob.exists?(first.id)

    perform_enqueued_jobs { delete transaction_receipt_url(@row) }

    assert_response :success
    assert_select "turbo-stream[target=?] input[type=file][aria-label=?]", dom_id(@row, :receipt), "Add receipt"
    assert_equal [ 0, 0, [] ], [ ActiveStorage::Attachment.count, ActiveStorage::Blob.count, stored_keys ]
  end

  test "refuses what is not a photo or a PDF whatever the browser calls it, and stores nothing" do
    kept = give_receipt(@row)
    refused = {
      "an HTML file named a.jpg" => [ "a.jpg", "image/jpeg", "<!DOCTYPE html><script>alert(1)</script>", "Choose a photo or a PDF." ],
      "a text file sent as a PDF" => [ "a.pdf", "application/pdf", "Lunch with Sam", "Choose a photo or a PDF." ],
      "an SVG" => [ "a.svg", "image/svg+xml", %(<svg xmlns="http://www.w3.org/2000/svg"/>), "Choose a photo or a PDF." ],
      "an empty file" => [ "a.pdf", "application/pdf", "", "Choose a photo or a PDF." ],
      "an 11 MB file" => [ "a.pdf", "application/pdf", PDF + "0".b * 11.megabytes, "That file is over 10 MB." ]
    }

    refused.each do |what, (name, declared, bytes, reason)|
      file = upload(name, bytes).tap { |upload| upload.content_type = declared }

      assert_no_difference [ -> { ActiveStorage::Blob.count }, -> { ActiveStorage::Attachment.count } ] do
        perform_enqueued_jobs { patch transaction_receipt_url(@row), params: { receipt: { file: } }, headers: { "Turbo-Frame" => "sheet" } }
      end

      assert_response :unprocessable_entity, what
      assert_select "turbo-stream[target=?] [role=alert]", dom_id(@row, :receipt), { text: reason }, what
      assert_equal kept, Transaction.find(@row.id).receipt.blob, what
    end
    assert_equal [ kept.key ], stored_keys
  end

  test "updates the Taxes page counts behind the sheet, and says a refusal on the row only without the sheet" do
    @row.label_for_taxes(tax_labels(:donations))

    patch transaction_receipt_url(@row), params: { receipt: { file: upload("a.txt", "words") } }

    assert_select "turbo-stream[target=?] [role=alert]", dom_id(@row, :row_receipt), text: "Choose a photo or a PDF."

    patch transaction_receipt_url(@row), params: { receipt: { file: upload("a.txt", "words") } }, headers: { "Turbo-Frame" => "sheet" }

    assert_select "turbo-stream[target=?] [role=alert]", dom_id(@row, :row_receipt), count: 0

    patch transaction_receipt_url(@row), params: { receipt: { file: upload("a.pdf", PDF) } }

    assert_select "turbo-stream[target=?] a", dom_id(@row, :row_receipt), text: "Receipt"
    assert_select "turbo-stream[target=receipts_count]", text: /Receipts 1 of 1/
    assert_select "turbo-stream[target=tax_folder_contents]", text: /1 file, named by date and place/
    assert_select "turbo-stream[target=?]", dom_id(tax_labels(:donations), :missing_receipts), text: /\A\s*\z/
  end

  test "asks for a file" do
    patch transaction_receipt_url(@row), params: { receipt: { file: "" } }

    assert_response :unprocessable_entity
    assert_equal 0, ActiveStorage::Blob.count
  end

  test "another user and a signed out visitor can neither replace nor remove it" do
    kept = give_receipt(@row)

    sign_in_as(users(:two))
    perform_enqueued_jobs do
      patch transaction_receipt_url(@row), params: { receipt: { file: upload("a.jpg", JPEG) } }
      assert_response :not_found
      delete transaction_receipt_url(@row)
      assert_response :not_found
    end

    delete session_url
    perform_enqueued_jobs do
      patch transaction_receipt_url(@row), params: { receipt: { file: upload("a.jpg", JPEG) } }
      assert_redirected_to new_session_url
      delete transaction_receipt_url(@row)
      assert_redirected_to new_session_url
    end

    assert_equal kept, Transaction.find(@row.id).receipt.blob
    assert_equal [ kept.key ], stored_keys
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
