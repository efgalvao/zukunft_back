class CreateInvestments < ActiveRecord::Migration[7.0]
  def change
    # Bancos legados já possuem a tabela: nada a fazer.
    return if table_exists?(:investments)

    create_table :investments do |t|
      t.string :type, null: false
      t.string :name, null: false
      t.decimal :invested_amount, precision: 15, scale: 2, default: 0.0, null: false
      t.decimal :current_amount, precision: 15, scale: 2, default: 0.0, null: false
      t.boolean :released, default: false, null: false
      t.references :account, null: false, index: true
      t.integer :shares_total, default: 0
      t.integer :kind, default: 7, null: false
      t.integer :bucket, default: 0, null: false

      t.timestamps
    end
  end
end
