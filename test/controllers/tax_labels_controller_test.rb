require "test_helper"

class TaxLabelsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in_as(users(:one))
  end

  test "Settings lists the labels to rename and a field to add one" do
    get settings_url

    assert_select "section#tax_labels" do
      assert_select "input[name='tax_label[name]'][value]", 3
      assert_select "form[action=?] input[aria-label='Rename Medical'][value=Medical]", tax_label_path(tax_labels(:medical))
      assert_select "form[action=?] input[aria-label='New tax label']", tax_labels_path
    end
  end

  test "Rename and Add stay where the page is, even after arriving at the section's anchor" do
    get settings_url

    assert_select "section#tax_labels form" do |forms|
      assert_equal [ "replace" ] * 4, forms.map { |form| form["data-turbo-action"] }
    end
  end

  test "adds a label" do
    post tax_labels_url, params: { tax_label: { name: "  Childcare " } }

    assert_redirected_to settings_url
    assert_equal 303, response.status
    assert_equal [ "Childcare", "Donations", "Medical", "Side work" ], users(:one).tax_labels.alphabetically.pluck(:name)
  end

  test "renames a label" do
    patch tax_label_url(tax_labels(:medical)), params: { tax_label: { name: "Health" } }

    assert_redirected_to settings_url
    assert_equal "Health", tax_labels(:medical).reload.name
  end

  test "renaming to a name already taken shows a message and changes nothing" do
    patch tax_label_url(tax_labels(:medical)), params: { tax_label: { name: "donations" } }
    follow_redirect!

    assert_select "section#tax_labels #alert", text: "Donations is already a tax label."
    assert_equal "Medical", tax_labels(:medical).reload.name
  end

  test "adding a name already taken shows a message and adds nothing" do
    assert_no_difference -> { TaxLabel.count } do
      post tax_labels_url, params: { tax_label: { name: "side-work" } }
    end
    follow_redirect!

    assert_select "#alert", text: "Side work is already a tax label."
  end

  test "another user's label is not found" do
    patch tax_label_url(tax_labels(:medical_two)), params: { tax_label: { name: "Mine now" } }

    assert_response :not_found
    assert_equal "Medical", tax_labels(:medical_two).reload.name
  end
end
