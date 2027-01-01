module TaxFolderScoped
  extend ActiveSupport::Concern

  included do
    before_action :set_folder, only: :show
  end

  private
    def set_folder
      year = params.fetch(:tax_year) { params[:year] }

      if !year.match?(/\A\d{4}\z/) || year.to_i > Date.current.year
        head :not_found
      else
        @folder = TaxFolder.new(Current.user, year.to_i)
      end
    end
end
