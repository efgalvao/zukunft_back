# A guarda evita conflito em bancos criados via db:schema:load, que já possuem a tabela
# (a migration legada que a criava foi removida no commit b17f64e).
class CreatePayments < ActiveRecord::Migration[7.0]
  def up
    return if table_exists?(:payments)

    create_table :payments do |t|
      t.references :financing, null: false, foreign_key: true
      t.boolean :ordinary, default: true
      t.integer :parcel, default: 0
      t.integer :paid_parcels, default: 1
      t.date :payment_date
      t.decimal :amortization, precision: 15, scale: 2, default: 0.0
      t.decimal :interest, precision: 15, scale: 2, default: 0.0
      t.decimal :insurance, precision: 15, scale: 2, default: 0.0
      t.decimal :fees, precision: 15, scale: 2, default: 0.0
      t.decimal :monetary_correction, precision: 15, scale: 2, default: 0.0
      t.decimal :adjustment, precision: 15, scale: 2, default: 0.0
      t.timestamps
    end
  end

  def down
    drop_table :payments, if_exists: true
  end
end
