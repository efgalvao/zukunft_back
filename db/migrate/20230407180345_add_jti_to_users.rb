# Adiciona a coluna exigida por Devise::JWT::RevocationStrategies::JTIMatcher.
#
# Escrita de forma idempotente porque existem bancos (produção) criados antes de
# esta migration ser versionada: neles a tabela users já existe, mas a coluna
# users.jti não. Sem os guards o deploy quebraria em PG::DuplicateColumn.
class AddJtiToUsers < ActiveRecord::Migration[7.0]
  def up
    add_column :users, :jti, :string unless column_exists?(:users, :jti)

    # Backfill: o JTIMatcher busca o usuário por jti, então toda linha precisa de
    # um valor único. gen_random_uuid() só existe a partir do PostgreSQL 13.
    pg_version = connection.select_value("SELECT current_setting('server_version_num')").to_i
    if pg_version >= 130_000
      execute 'UPDATE users SET jti = gen_random_uuid()::text WHERE jti IS NULL'
    else
      execute <<~SQL.squish
        UPDATE users
           SET jti = md5(random()::text || clock_timestamp()::text || id::text)
         WHERE jti IS NULL
      SQL
    end

    change_column_null :users, :jti, false
    add_index :users, :jti, unique: true, if_not_exists: true
  end

  def down
    # No-op: a coluna é obrigatória para o JTIMatcher e removê-la invalidaria
    # todos os tokens em uso.
  end
end
