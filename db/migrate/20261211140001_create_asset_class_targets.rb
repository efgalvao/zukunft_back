# A guarda evita conflito em bancos criados via db:schema:load, que já possuem a tabela
# (a migration legada que a criava foi removida no commit b17f64e).
class CreateAssetClassTargets < ActiveRecord::Migration[7.0]
  def up
    return if table_exists?(:asset_class_targets)

    create_table :asset_class_targets do |t|
      t.references :user, null: false, foreign_key: true
      t.integer :kind, null: false
      t.decimal :target_percentage, precision: 5, scale: 2, default: 0.0, null: false
      t.timestamps
      t.index %i[user_id kind], unique: true
    end
  end

  def down
    drop_table :asset_class_targets, if_exists: true
  end
end
