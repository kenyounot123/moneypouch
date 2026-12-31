require "test_helper"

class TaxLabelTest < ActiveSupport::TestCase
  test "a new account starts with the three labels" do
    user = User.create!(username: "new", password: "password")

    assert_equal [ "Donations", "Medical", "Side work" ], user.tax_labels.alphabetically.pluck(:name)
  end

  test "closest_to finds a label by its whole name or a start of it, ignoring case, spaces and punctuation" do
    labels = users(:one).tax_labels

    assert_equal tax_labels(:side_work), labels.closest_to("SIDE-WORK")
    assert_equal tax_labels(:side_work), labels.closest_to("side")
    assert_equal tax_labels(:medical), labels.closest_to(" med. ")
  end

  test "closest_to takes the exact name over a longer one and refuses a start two labels share" do
    med = users(:one).tax_labels.create!(name: "Med")

    assert_equal med, users(:one).tax_labels.closest_to("med")
    assert_nil users(:one).tax_labels.closest_to("me")
  end

  test "closest_to finds nothing for an unknown word, the middle of a name, or punctuation" do
    labels = users(:one).tax_labels

    assert_nil labels.closest_to("rent")
    assert_nil labels.closest_to("work")
    assert_nil labels.closest_to("--")
    assert_nil labels.closest_to("")
  end

  test "closest_to stays within the account asking" do
    assert_nil users(:two).tax_labels.closest_to("side")
  end

  test "a name needs a letter or a number" do
    label = users(:one).tax_labels.new(name: " -- ")

    assert_not label.save
    assert_equal [ "A tax label needs a letter or a number." ], label.errors.full_messages
  end

  test "two labels cannot differ only by case, spaces and punctuation" do
    label = users(:one).tax_labels.new(name: "side-WORK")

    assert_not label.save
    assert_equal [ "Side work is already a tax label." ], label.errors.full_messages
  end

  test "two accounts can each hold the same name" do
    assert users(:two).tax_labels.create(name: "Donations").persisted?
  end

  test "revise renames a label" do
    assert tax_labels(:medical).revise(name: "  Health   care ")
    assert_equal "Health care", tax_labels(:medical).reload.name
  end

  test "revise can respell a label's own name" do
    assert tax_labels(:side_work).revise(name: "Sidework")
    assert_equal "Sidework", tax_labels(:side_work).reload.name
  end

  test "revise onto a taken name refuses and changes nothing" do
    assert_not tax_labels(:medical).revise(name: "donations")
    assert_equal [ "Donations is already a tax label." ], tax_labels(:medical).errors.full_messages
    assert_equal "Medical", tax_labels(:medical).reload.name
  end
end
