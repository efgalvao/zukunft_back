class CreateAccounts < ActiveRecord::Migration[7.0]
  def change
    # Bancos legados já possuem a tabela: nada a fazer.
    return if table_exists?(:accounts)

    create_table :accounts do |t|
      t.string :name, null: false
      t.references :user, null: false, foreign_key: true
      t.decimal :balance, precision: 15, scale: 2, default: 0.0, null: false
      t.string :type

      t.timestamps
    end
  end
end
