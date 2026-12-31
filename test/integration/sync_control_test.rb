require "test_helper"

class SyncControlTest < ActionDispatch::IntegrationTest
  setup do
    travel_to Time.utc(2026, 10, 6, 18)
    sign_in_as(users(:one))
    cookies[:time_zone] = "America/Los_Angeles"
  end

  test "a user with no bank is offered to connect one" do
    on_both_pages do
      assert_select "a[href=?][data-turbo-frame=_top]", new_simplefin_access_path, text: "Connect your bank", minimum: 1
      assert_select "[data-field=sync-status]", count: 0
      assert_select "form[action=?]", simplefin_sync_path, count: 0
    end
  end

  test "a disconnected bank reads like none at all" do
    connected.disconnect

    on_both_pages do
      assert_select "a[href=?]", new_simplefin_access_path, text: "Connect your bank", minimum: 1
      assert_select "[data-field=sync-status]", count: 0
    end
  end

  test "a connection with no accounts picked points to Settings" do
    connect_simplefin

    on_both_pages do
      assert_status "Connected. Pick the accounts you spend from."
      assert_select "a[href=?][data-turbo-frame=_top]", settings_path, text: "See Settings"
      assert_select "form[action=?]", simplefin_sync_path, count: 0
    end
  end

  test "access turned off at SimpleFIN offers to reconnect" do
    connected.revoke

    on_both_pages do
      assert_status "SimpleFIN stopped sharing your banks"
      assert_select "a[href=?][data-turbo-frame=_top]", new_simplefin_access_path, text: "Reconnect"
      assert_select "form[action=?]", simplefin_sync_path, count: 0
    end
  end

  test "a running sync says so and cannot be started again" do
    access = connected
    travel 14.hours
    access.syncs.create!

    on_both_pages do
      assert_status "Synced 14 hr ago"
      assert_select "button[disabled]", text: "Syncing…"
      assert_select "button[disabled] .icon--sync.animate-spin"
      assert_select "form[action=?]", simplefin_sync_path, count: 0
    end
  end

  test "an ended subscription offers to renew beside a quiet Sync now" do
    access = connected
    access.syncs.create!(finished_at: Time.current, failure: "lapsed")

    on_both_pages do
      assert_status "Your SimpleFIN subscription ended"
      assert_select "form[action=?][data-turbo-frame=_top] button.header-button", simplefin_sync_path, text: "Sync now"
      assert_select "a[target=_blank][href=?]", SimplefinHelper::SIMPLEFIN_URL, text: "Renew on SimpleFIN"
    end
  end

  test "after 20 syncs in a day it says when the next one is possible" do
    access = connected
    travel_to Time.utc(2026, 10, 6, 22, 40)
    access.syncs.destroy_all
    20.times { access.syncs.create!(finished_at: Time.current) }

    travel 1.hour
    on_both_pages do
      assert_status "That's 20 tries in a day. You can sync again tomorrow at 3:40 PM"
      assert_select "button[disabled]", text: "Sync now"
      assert_select "form[action=?]", simplefin_sync_path, count: 0
    end

    travel 8.hours
    get root_url
    assert_status "That's 20 tries in a day. You can sync again at 3:40 PM"
  end

  test "Settings says why Sync now is held back after 20 syncs in a day" do
    access = connected
    access.syncs.destroy_all
    20.times { access.syncs.create!(finished_at: Time.current) }
    travel 1.hour

    get settings_url

    assert_select "#bank_sync [data-field=sync-status]", text: "That's 20 tries in a day. You can sync again tomorrow at 11:00 AM"
    assert_select "#bank_sync button[disabled]", text: "Sync now"
    assert_select "form[action=?]", simplefin_sync_path, count: 0
  end

  test "Settings keeps quiet about the limit while syncs are left" do
    connected

    get settings_url

    assert_select "[data-field=sync-status]", count: 0
    assert_select "#bank_sync form[action=?] button", simplefin_sync_path, text: "Sync now"
  end

  test "a sync SimpleFIN did not answer says so with the last one that worked" do
    access = connected
    travel 14.hours
    access.syncs.create!(finished_at: Time.current, failure: "unavailable")

    on_both_pages do
      assert_status "SimpleFIN didn't answer. Last synced 14 hr ago"
      assert_select "form[action=?][data-turbo-frame=_top] button", simplefin_sync_path, text: "Sync now"
    end
  end

  test "a sync waiting on SimpleFIN says so everywhere and cannot be started again" do
    access = connected
    travel 14.hours
    access.syncs.create!(attempts: 2)

    on_both_pages do
      assert_status "SimpleFIN is still preparing your data"
      assert_select "button[disabled]", text: "Syncing…"
    end

    get settings_url
    assert_select "#bank_sync [data-field=sync-status]", text: "SimpleFIN is still preparing your data"
    assert_select "#bank_sync button[disabled]", text: "Syncing…"
  end

  test "a sync SimpleFIN was never ready for says so with the last one that worked" do
    access = connected
    travel 14.hours
    access.syncs.create!(finished_at: Time.current, failure: "not_ready", attempts: 5)

    on_both_pages do
      assert_status "SimpleFIN isn't ready yet. Last synced 14 hr ago"
      assert_select "form[action=?] button", simplefin_sync_path, text: "Sync now"
    end
  end

  test "an abandoned sync with none before it has no last time to give" do
    access = connected
    access.syncs.destroy_all
    access.syncs.create!(finished_at: Time.current, failure: "abandoned")

    get root_url

    assert_status "SimpleFIN didn't answer."
  end

  test "a sync under an hour old says what it brought" do
    connected

    on_both_pages do
      assert_status "Synced just now, 9 new"
      assert_select "form[action=?] button", simplefin_sync_path, text: "Sync now"
    end
  end

  test "a sync that found nothing says nothing new, and an older one only says when" do
    access = connected
    travel 2.hours
    sync_again(access)

    get root_url
    assert_status "Synced just now, nothing new"

    travel 12.minutes
    get root_url
    assert_status "Synced 12 min ago, nothing new"

    travel 14.hours
    get root_url
    assert_status "Synced 14 hr ago"
  end

  test "the demo shows no sync control" do
    with_demo do
      on_both_pages do
        assert_select "[data-field=sync-status]", count: 0
        assert_select "button", text: "Sync now", count: 0
        assert_select "a[href=?]", new_simplefin_access_path, text: "Connect your bank", count: 0
      end
    end
  end

  private
    def connected
      activate(connect_simplefin)
    end

    def on_both_pages
      [ root_url, transactions_url ].each do |url|
        get url
        assert_response :success
        yield
      end
    end

    def assert_status(text)
      statuses = css_select("[data-field=sync-status]").map { |status| status.text.strip }

      assert_equal [ text, text ], statuses
    end
end
