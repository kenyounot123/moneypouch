class TaxLabelsController < ApplicationController
  def create
    save Current.user.tax_labels.new
  end

  def update
    save Current.user.tax_labels.find(params.expect(:id))
  end

  private
    def save(tax_label)
      if tax_label.revise(tax_label_params)
        redirect_back_or_to settings_path, status: :see_other
      else
        redirect_back_or_to settings_path, alert: tax_label.errors.full_messages.to_sentence, status: :see_other
      end
    end

    def tax_label_params
      params.expect(tax_label: [ :name ])
    end
end
