module Transaction::Receiptable
  extend ActiveSupport::Concern

  LARGEST_RECEIPT = 10.megabytes
  RECEIPT_EXTENSIONS = { "image/jpeg" => ".jpg", "image/png" => ".png", "image/webp" => ".webp", "application/pdf" => ".pdf" }
  RECEIPT_SIGNATURES = {
    "image/jpeg" => /\A\xFF\xD8\xFF/n,
    "image/png" => /\A\x89PNG\r\n\x1A\n/n,
    "image/webp" => /\ARIFF....WEBP/mn,
    "application/pdf" => /\A%PDF-/n
  }

  included do
    has_one_attached :receipt

    scope :with_receipt, -> { where.associated(:receipt_attachment) }
  end

  class_methods do
    def receipt_types
      RECEIPT_SIGNATURES.keys
    end

    def erase
      with_receipt.destroy_all
      delete_all
    end

    def purge_unused_receipts
      ActiveStorage::Blob.unattached.where(created_at: ..2.days.ago).find_each(&:purge_later)
    end
  end

  def receipt?
    receipt.attached?
  end

  def receipt_stored?
    receipt? && receipt.service.exist?(receipt.key)
  end

  def receipt_extension
    RECEIPT_EXTENSIONS.fetch(receipt.content_type)
  end

  def keep_receipt(file)
    content_type = receipt_type_of(file)

    if content_type.nil?
      refuse_receipt "Choose a photo or a PDF."
    elsif file.size > LARGEST_RECEIPT
      refuse_receipt "That file is over 10 MB."
    else
      blob = ActiveStorage::Blob.create_and_upload!(io: file.tempfile, filename: file.original_filename, content_type:, identify: false)
      with_lock { update!(receipt: blob) }
      true
    end
  end

  def remove_receipt
    receipt.purge_later
  end

  def hand_receipt_to(rows)
    if receipt?
      transaction do
        rows.reject(&:receipt?).each { |row| row.update!(receipt: receipt.blob) }

        if rows.any? { |row| row.receipt.blob == receipt.blob }
          receipt.detach
        end
      end
    end
  end

  def take_receipt_of(copy)
    if copy.receipt?
      transaction do
        own = receipt.blob
        receipt.detach
        copy.hand_receipt_to([ self ])

        if own && own != receipt.blob
          copy.update!(receipt: own)
        end
      end
    end
  end

  private
    def receipt_type_of(file)
      if file.respond_to?(:tempfile)
        start = file.tempfile.read(12).to_s
        file.tempfile.rewind

        RECEIPT_SIGNATURES.find { |_, signature| signature.match?(start) }&.first
      end
    end

    def refuse_receipt(reason)
      errors.add(:receipt, reason)
      false
    end
end
