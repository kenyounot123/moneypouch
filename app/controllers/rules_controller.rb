class RulesController < ApplicationController
  unavailable_in_demo

  before_action :set_rule, only: %i[ update destroy ]

  def index
    @rules = Current.user.rules.alphabetically.with_row_counts
    @categories = Current.user.categories.alphabetically
  end

  def update
    choice = categorization_params

    if @rule.categorize_as(category: choice[:category], transfer: choice[:transfer])
      redirect_back_or_to rules_path, status: :see_other
    else
      redirect_back_or_to rules_path, alert: @rule.errors.full_messages.to_sentence, status: :see_other
    end
  end

  def destroy
    @rule.destroy
    redirect_back_or_to rules_path, status: :see_other
  end

  private
    def set_rule
      @rule = Current.user.rules.find(params.expect(:id))
    end

    def categorization_params
      params.expect(categorization: [ :category, :transfer ])
    end
end
