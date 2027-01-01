require "test_helper"

class Transaction::ReceiptableTest < ActiveSupport::TestCase
  setup do
    @row = users(:one).transactions.create!(name: "Red Cross", amount_in_cents: -5_000, occurred_on: "2026-05-01")
  end

  test "keeps a JPEG, PNG, WebP or PDF, typed by its own bytes and not its name" do
    { "image/jpeg" => JPEG, "image/png" => PNG, "image/webp" => WEBP, "application/pdf" => PDF }.each do |content_type, bytes|
      perform_enqueued_jobs { give_receipt(@row, bytes, name: "page.html") }

      assert_equal content_type, @row.receipt.content_type
      assert_equal bytes, @row.receipt.download
      assert_equal [ @row.receipt.key ], stored_keys
    end
    assert_equal 1, ActiveStorage::Blob.count
  end

  test "keeps a file of exactly 10 MB" do
    give_receipt(@row, PDF + "0".b * (10.megabytes - PDF.bytesize))

    assert_equal 10.megabytes, @row.receipt.byte_size
  end

  test "refuses anything else, stores nothing and keeps the old receipt" do
    kept = give_receipt(@row)
    refused = {
      "an HTML file named like a photo" => [ "a.jpg", "<!DOCTYPE html><script>alert(1)</script>", "Choose a photo or a PDF." ],
      "a text file named like a PDF" => [ "notes.pdf", "Lunch with Sam", "Choose a photo or a PDF." ],
      "script that mentions a PDF header" => [ "a.pdf", "<script>alert(1)</script> %PDF-1.7", "Choose a photo or a PDF." ],
      "an SVG" => [ "a.png", %(<svg xmlns="http://www.w3.org/2000/svg"><script>alert(1)</script></svg>), "Choose a photo or a PDF." ],
      "a GIF" => [ "a.gif", "GIF89a\x01\x00", "Choose a photo or a PDF." ],
      "an empty file" => [ "empty.pdf", "", "Choose a photo or a PDF." ],
      "an 11 MB file" => [ "big.pdf", PDF + "0".b * 11.megabytes, "That file is over 10 MB." ]
    }

    refused.each do |what, (name, bytes, reason)|
      row = Transaction.find(@row.id)

      assert_no_difference [ -> { ActiveStorage::Blob.count }, -> { ActiveStorage::Attachment.count } ] do
        assert_not perform_enqueued_jobs { row.keep_receipt(upload(name, bytes)) }, what
      end
      assert_equal [ reason ], row.errors[:receipt], what
      assert_equal kept, row.receipt.blob, what
    end
    assert_equal [ kept.key ], stored_keys
  end

  test "refuses a request that carries no file" do
    [ nil, "", "receipt.pdf" ].each do |nothing|
      assert_not @row.keep_receipt(nothing), nothing.inspect
    end
    assert_equal 0, ActiveStorage::Blob.count
  end

  test "keeps the old receipt when the new file cannot be written" do
    kept = give_receipt(@row)
    service = ActiveStorage::Blob.service
    service.define_singleton_method(:upload) { |*, **| raise Errno::ENOSPC }

    assert_raises Errno::ENOSPC do
      @row.keep_receipt(upload("next.jpg", JPEG))
    end
    perform_enqueued_jobs

    assert_equal kept, Transaction.find(@row.id).receipt.blob
    assert_equal [ kept.key ], stored_keys
  ensure
    service.singleton_class.remove_method(:upload)
  end

  test "a hand-over that fails partway moves nothing and deletes no file" do
    taker, broken = 2.times.map { users(:one).transactions.create!(name: "Red Cross", amount_in_cents: -5_000, occurred_on: "2026-05-01") }
    broken.update_columns(name: "")
    kept = give_receipt(@row)

    assert_raises ActiveRecord::RecordInvalid do
      @row.hand_receipt_to([ taker, broken ])
    end
    perform_enqueued_jobs

    assert_equal [ kept, nil, nil ], [ @row, taker, broken ].map { |row| Transaction.find(row.id).receipt.blob }
    assert_equal [ kept.key ], stored_keys
  end

  test "a trade of receipts that fails partway moves nothing and deletes no file" do
    copy = users(:one).transactions.create!(name: "Red Cross", amount_in_cents: -5_000, occurred_on: "2026-05-01")
    own = give_receipt(@row, PDF)
    theirs = give_receipt(copy, JPEG)
    copy.update_columns(name: "")

    assert_raises ActiveRecord::RecordInvalid do
      @row.take_receipt_of(copy)
    end
    perform_enqueued_jobs

    assert_equal [ own, theirs ], [ @row, copy ].map { |row| Transaction.find(row.id).receipt.blob }
    assert_equal [ own.key, theirs.key ].sort, stored_keys
  end

  test "keeps its receipt when the tax label comes off" do
    @row.label_for_taxes(tax_labels(:donations))
    kept = give_receipt(@row)

    perform_enqueued_jobs { @row.forget_tax_answer }

    assert_equal kept, Transaction.find(@row.id).receipt.blob
    assert_equal [ kept.key ], stored_keys
  end
end
