class CreateAccountReports < ActiveRecord::Migration[7.0]
  def change
    # Bancos legados já possuem a tabela: nada a fazer.
    return if table_exists?(:account_reports)

    create_table :account_reports do |t|
      t.references :account, null: false, foreign_key: true
      t.date :date
      t.decimal :initial_account_balance, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :final_account_balance, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :month_balance, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :month_income, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :month_expense, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :month_invested, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :month_earnings, precision: 15, scale: 2, default: 0.0, null: false
      t.integer :reference
      t.decimal :invoice_payment, precision: 10, scale: 2, default: 0.0

      t.timestamps
    end
  end
end
