# Fecha a diferença entre a estrutura declarada no db/schema.rb e o que as migrations criam.
# Em bancos alinhados via db:schema:load todas as operações são no-op.
class SyncSchemaWithModels < ActiveRecord::Migration[7.0]
  def up
    add_column :accounts, :kind, :integer, default: 0, null: false unless column_exists?(:accounts, :kind)
    add_index :accounts, %i[name user_id], unique: true unless index_exists?(:accounts, %i[name user_id])
    add_foreign_key :investments, :accounts unless foreign_key_exists?(:investments, :accounts)

    %i[accounts account_reports categories].each do |table|
      next if foreign_key_exists?(:transactions, table)

      add_foreign_key :transactions, table
    end

    add_index :transactions, :recurrence unless index_exists?(:transactions, :recurrence)
  end

  def down
    # Migration de sincronização: o rollback não remove colunas/índices usados pelos models.
  end
end
