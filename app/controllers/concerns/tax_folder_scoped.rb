module TaxFolderScoped
  extend ActiveSupport::Concern

  included do
    before_action :set_folder, only: :show
  end

  private
    def set_folder
      year = request.path_parameters.values_at(:tax_year, :year).compact.first

      if !year.match?(/\A\d{4}\z/) || year.to_i > Date.current.year
        head :not_found
      else
        @folder = TaxFolder.new(Current.user, year.to_i)
      end
    end
end
