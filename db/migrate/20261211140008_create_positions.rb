# A guarda evita conflito em bancos criados via db:schema:load, que já possuem a tabela
# (a migration legada que a criava foi removida no commit b17f64e).
class CreatePositions < ActiveRecord::Migration[7.0]
  def up
    return if table_exists?(:positions)

    create_table :positions do |t|
      t.references :positionable, polymorphic: true, null: false
      t.date :date
      t.decimal :amount, precision: 15, scale: 2, default: 0.0, null: false
      t.integer :shares, default: 0, null: false
      t.timestamps
    end
  end

  def down
    drop_table :positions, if_exists: true
  end
end
