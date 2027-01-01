class Taxes::DownloadsController < ApplicationController
  include TaxFolderScoped

  def show
    zip = @folder.zip
    request.env["rack.tempfiles"] << zip
    response.headers["Cache-Control"] = "private, no-store"
    send_file zip.path, filename: "moneypouch-taxes-#{@folder.year}.zip", type: "application/zip"
  end
end
