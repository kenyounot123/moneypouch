require "test_helper"

class Taxes::DownloadsControllerTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.utc(2027, 1, 2, 18)
    @user = users(:one)
    sign_in_as(@user)
    @user.transactions.destroy_all
    @row = @user.transactions.create!(amount_in_cents: -2_410, occurred_on: "2026-04-19", name: "CVS", tax_label: tax_labels(:medical))
    give_receipt(@row)
  end

  test "asks for a sign in" do
    delete session_url

    get tax_download_url(2026)

    assert_redirected_to new_session_url
  end

  test "sends the year's folder as a zip and deletes it once sent" do
    get tax_download_url(2026)

    assert_response :success
    assert_equal "application/zip", response.media_type
    assert_match(/\Aattachment; filename="moneypouch-taxes-2026.zip"/, response.headers["Content-Disposition"])
    assert_equal "private, no-store", response.headers["Cache-Control"]
    assert_equal [ "Receipts/Medical/2026-04-19 CVS 24.10.pdf", "Summary.csv", "Transactions.csv" ], entry_names.sort
    assert_equal [ nil ], request.env["rack.tempfiles"].map(&:path)
  end

  test "answers 404 for a future year and for anything but four digits" do
    %w[ 2028 26 20260 abcd ].each do |year|
      get "/taxes/#{year}/download"

      assert_response :not_found, year
    end
  end

  test "works in the demo" do
    with_demo do
      get tax_download_url(2026)
    end

    assert_response :success
  end

  private
    def entry_names
      Zip::File.open_buffer(StringIO.new(response.body)).entries.map(&:name)
    end
end
