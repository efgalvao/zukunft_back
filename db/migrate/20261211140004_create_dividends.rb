# A guarda evita conflito em bancos criados via db:schema:load, que já possuem a tabela
# (a migration legada que a criava foi removida no commit b17f64e).
class CreateDividends < ActiveRecord::Migration[7.0]
  def up
    return if table_exists?(:dividends)

    create_table :dividends do |t|
      t.references :investment, null: false, foreign_key: true
      t.decimal :amount, precision: 15, scale: 2, default: 0.0, null: false
      t.date :date, null: false
      t.timestamps
      t.integer :shares
    end
  end

  def down
    drop_table :dividends, if_exists: true
  end
end
