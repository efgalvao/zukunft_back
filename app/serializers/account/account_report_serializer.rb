module Account
  class AccountReportSerializer
    include JSONAPI::Serializer
    attributes :initial_account_balance, :final_account_balance, :month_balance, :month_income, :month_expense, :month_invested,
               :month_earnings, :invoice_payment, :date, :reference
  end
end
