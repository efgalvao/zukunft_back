class CreateCategories < ActiveRecord::Migration[7.0]
  def change
    # Bancos legados já possuem a tabela: nada a fazer.
    return if table_exists?(:categories)

    create_table :categories do |t|
      t.references :user, null: false, foreign_key: true
      t.string :name, null: false

      t.timestamps
    end
  end
end
