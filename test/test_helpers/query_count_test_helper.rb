module QueryCountTestHelper
  def count_queries(&)
    count = 0
    counter = ->(*, payload) { count += 1 unless payload[:name] == "SCHEMA" }
    ActiveSupport::Notifications.subscribed(counter, "sql.active_record", &)
    count
  end
end

ActiveSupport.on_load(:active_support_test_case) do
  include QueryCountTestHelper
end
