# A guarda evita conflito em bancos criados via db:schema:load, que já possuem a tabela
# (a migration legada que a criava foi removida no commit b17f64e).
class CreateInterestOnEquities < ActiveRecord::Migration[7.0]
  def up
    return if table_exists?(:interest_on_equities)

    create_table :interest_on_equities do |t|
      t.references :investment, null: false, foreign_key: true
      t.decimal :amount, precision: 15, scale: 2, null: false
      t.date :date, null: false
      t.timestamps
    end
  end

  def down
    drop_table :interest_on_equities, if_exists: true
  end
end
