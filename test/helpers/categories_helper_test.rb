require "test_helper"

class CategoriesHelperTest < ActionView::TestCase
  setup do
    @user = users(:one)
    @category = @user.categories.create!(name: "Snacks")
  end

  test "deleting a category with one transaction asks in the singular" do
    add_transactions 1

    assert_equal "Delete Snacks? Its 1 transaction becomes uncategorized.", question
  end

  test "deleting an excluded category with one transaction says it counts again" do
    add_transactions 1
    @category.update!(excluded: true)

    assert_equal "Delete Snacks? Its 1 transaction becomes uncategorized and counts in your totals again.", question
  end

  test "deleting a category with several transactions asks in the plural" do
    add_transactions 2
    @category.update!(excluded: true)

    assert_equal "Delete Snacks? Its 2 transactions become uncategorized and count in your totals again.", question
  end

  test "deleting an empty category only asks" do
    assert_equal "Delete Snacks?", question
  end

  private
    def add_transactions(count)
      count.times { @user.transactions.create!(name: "Chips", amount_in_cents: -300, occurred_on: Date.current, category: @category) }
    end

    def question
      delete_category_question(@category, Category::Usage.new(@user, Category::Span.new(last: Date.current.beginning_of_month, length: 1)))
    end
end
