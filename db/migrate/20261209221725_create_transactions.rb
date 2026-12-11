class CreateTransactions < ActiveRecord::Migration[7.0]
  def change
    # Bancos legados já possuem a tabela: nada a fazer.
    return if table_exists?(:transactions)

    create_table :transactions do |t|
      t.references :account, null: false, index: true
      t.references :account_report, null: true, index: true
      t.references :category, null: true, index: true
      t.decimal :amount, precision: 15, scale: 2, default: 0.0, null: false
      t.integer :kind, default: 0, null: false
      t.string :title, null: false
      t.date :date
      t.timestamps
      t.integer :group
      t.string :type
      t.integer :recurrence, default: 0, null: false
    end
  end
end
