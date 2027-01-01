module ReceiptTestHelper
  JPEG = "\xFF\xD8\xFF\xE0\x00\x10JFIF\x00".b
  PNG = "\x89PNG\r\n\x1A\n\x00\x00\x00\rIHDR".b
  WEBP = "RIFF\x24\x00\x00\x00WEBPVP8 ".b
  PDF = "%PDF-1.7\n%\xE2\xE3\xCF\xD3\n".b

  def give_receipt(transaction, bytes = PDF, name: "receipt.pdf")
    assert transaction.keep_receipt(upload(name, bytes)), transaction.errors.full_messages.to_sentence
    transaction.receipt.blob
  end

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
