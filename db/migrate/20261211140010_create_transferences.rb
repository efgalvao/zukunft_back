# A guarda evita conflito em bancos criados via db:schema:load, que já possuem a tabela
# (a migration legada que a criava foi removida no commit b17f64e).
class CreateTransferences < ActiveRecord::Migration[7.0]
  def up
    return if table_exists?(:transferences)

    create_table :transferences do |t|
      t.references :sender
      t.references :receiver
      t.references :user, null: false, foreign_key: true
      t.date :date, null: false
      t.decimal :amount, precision: 15, scale: 2, default: 0.0, null: false
      t.timestamps
    end
  end

  def down
    drop_table :transferences, if_exists: true
  end
end
