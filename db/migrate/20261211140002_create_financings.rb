# A guarda evita conflito em bancos criados via db:schema:load, que já possuem a tabela
# (a migration legada que a criava foi removida no commit b17f64e).
class CreateFinancings < ActiveRecord::Migration[7.0]
  def up
    return if table_exists?(:financings)

    create_table :financings do |t|
      t.string :name, null: false
      t.decimal :borrowed_value, precision: 15, scale: 2, default: 0.0, null: false
      t.integer :installments, default: 0, null: false
      t.references :user, null: false, foreign_key: true
      t.timestamps
    end
  end

  def down
    drop_table :financings, if_exists: true
  end
end
