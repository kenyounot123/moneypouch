require "test_helper"

class Transaction::TaxableTest < ActiveSupport::TestCase
  setup do
    @coffee = transactions(:coffee)
  end

  test "a row starts unanswered and can be labelled, left out of taxes, or forgotten" do
    assert_equal [ nil, false ], tax_answer

    @coffee.label_for_taxes(tax_labels(:medical))
    assert_equal [ tax_labels(:medical), false ], tax_answer

    @coffee.leave_out_of_taxes
    assert_equal [ nil, true ], tax_answer

    @coffee.label_for_taxes(tax_labels(:donations))
    assert_equal [ tax_labels(:donations), false ], tax_answer

    @coffee.forget_tax_answer
    assert_equal [ nil, false ], tax_answer
  end

  test "the database refuses a label on a row left out of taxes" do
    @coffee.leave_out_of_taxes

    assert_raises(ActiveRecord::StatementInvalid) { @coffee.update_columns(tax_label_id: tax_labels(:medical).id) }
  end

  test "changing the category leaves the label" do
    @coffee.label_for_taxes(tax_labels(:medical))

    @coffee.categorize_as(category: "Health", transfer: false)

    assert_equal [ "Health", tax_labels(:medical) ], [ @coffee.reload.category.name, @coffee.tax_label ]
  end

  test "answering for taxes leaves the category and every total" do
    before = [ @coffee.category, Transaction.spent, Transaction.income, Transaction.net ]

    @coffee.label_for_taxes(tax_labels(:medical))
    assert_equal before, [ @coffee.reload.category, Transaction.spent, Transaction.income, Transaction.net ]

    @coffee.leave_out_of_taxes
    assert_equal before, [ @coffee.reload.category, Transaction.spent, Transaction.income, Transaction.net ]
  end

  test "taking another row's answer lets a label beat No and No beat none, and keeps its own label" do
    medical, donations = tax_labels(:medical), tax_labels(:donations)

    {
      [ nil, nil ] => nil, [ nil, :no ] => :no, [ nil, medical ] => medical,
      [ :no, nil ] => :no, [ :no, :no ] => :no, [ :no, medical ] => medical,
      [ donations, nil ] => donations, [ donations, :no ] => donations, [ donations, medical ] => donations
    }.each do |(mine, theirs), result|
      paycheck = transactions(:paycheck)
      answer(@coffee, mine)
      answer(paycheck, theirs)

      @coffee.take_tax_answer_from(paycheck)

      assert_equal [ (result unless result == :no), result == :no ], tax_answer, "#{mine.try(:name) || mine.inspect} taking #{theirs.try(:name) || theirs.inspect}"
    end
  end

  private
    def tax_answer
      @coffee.reload
      [ @coffee.tax_label, @coffee.left_out_of_taxes? ]
    end

    def answer(row, choice)
      case choice
      when nil then row.forget_tax_answer
      when :no then row.leave_out_of_taxes
      else row.label_for_taxes(choice)
      end
    end
end
