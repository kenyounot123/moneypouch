module ReceiptTestHelper
  def stored_keys
    Dir.glob("**/*", base: ActiveStorage::Blob.service.root)
      .select { |path| File.file?(File.join(ActiveStorage::Blob.service.root, path)) }
      .map { |path| File.basename(path) }
      .sort
  end
end

ActiveSupport.on_load(:active_support_test_case) do
  include ReceiptTestHelper

  parallelize_setup do |worker|
    ActiveStorage::Blob.service.root = "#{ActiveStorage::Blob.service.root}-#{worker}"
  end

  teardown do
    FileUtils.rm_rf(ActiveStorage::Blob.service.root)
  end
end
