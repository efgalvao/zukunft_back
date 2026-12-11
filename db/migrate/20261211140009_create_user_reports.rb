# A guarda evita conflito em bancos criados via db:schema:load, que já possuem a tabela
# (a migration legada que a criava foi removida no commit b17f64e).
class CreateUserReports < ActiveRecord::Migration[7.0]
  def up
    return if table_exists?(:user_reports)

    create_table :user_reports do |t|
      t.date :date
      t.decimal :savings, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :investments, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :total, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :incomes, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :expenses, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :invested, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :balance, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :card_expenses, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :earnings, precision: 15, scale: 2, default: 0.0, null: false
      t.string :reference, null: false
      t.references :user, null: false, foreign_key: true
      t.timestamps
      t.decimal :invoice_payments, precision: 10, scale: 2, default: 0.0
      t.decimal :redeemed, precision: 10, scale: 2, default: 0.0
      t.index %i[user_id reference], unique: true
    end
  end

  def down
    drop_table :user_reports, if_exists: true
  end
end
