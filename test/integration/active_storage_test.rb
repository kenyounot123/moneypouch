require "test_helper"

class ActiveStorageTest < ActionDispatch::IntegrationTest
  test "none of Rails' own file addresses answer, signed in or out" do
    blob = ActiveStorage::Blob.create_and_upload!(io: StringIO.new("%PDF-1.7"), filename: "receipt.pdf", content_type: "application/pdf", identify: false)
    requests = [
      [ :get, "/rails/active_storage/blobs/redirect/#{blob.signed_id}/receipt.pdf" ],
      [ :get, "/rails/active_storage/blobs/proxy/#{blob.signed_id}/receipt.pdf" ],
      [ :get, "/rails/active_storage/blobs/#{blob.signed_id}/receipt.pdf" ],
      [ :get, "/rails/active_storage/disk/#{blob.signed_id}/receipt.pdf" ],
      [ :put, "/rails/active_storage/disk/#{blob.signed_id}" ],
      [ :post, "/rails/active_storage/direct_uploads" ]
    ]

    [ nil, users(:one) ].each do |user|
      sign_in_as(user) if user

      requests.each do |verb, path|
        send(verb, path, params: { blob: { filename: "a.pdf", byte_size: 1, checksum: "x", content_type: "application/pdf" } })

        assert_response :not_found, "#{verb} #{path}"
      end
    end
  end
end
