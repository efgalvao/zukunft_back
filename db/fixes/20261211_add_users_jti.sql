-- Correção pontual do banco de PRODUÇÃO (rodar com psql).
--
-- Sintoma: 500 no POST /login com
--   NameError (undefined local variable or method `jti')
--
-- Causa: app/models/user.rb usa Devise::JWT::RevocationStrategies::JTIMatcher,
-- que chama `jti` dentro de #jwt_payload. A coluna users.jti não existe no
-- banco de produção porque a migration db/migrate/20230407180345_add_jti_to_users.rb
-- nunca foi registrada em schema_migrations (o banco veio de um schema antigo).
--
-- Idempotente: pode ser executado mais de uma vez sem efeito colateral.
-- Funciona em PostgreSQL 9.x+ (usa gen_random_uuid() quando >= 13, md5 caso contrário).
--
-- Uso:
--   psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/fixes/20261211_add_users_jti.sql

BEGIN;

-- 1) Coluna obrigatória pelo JTIMatcher
ALTER TABLE users ADD COLUMN IF NOT EXISTS jti varchar;

-- 2) Backfill: cada usuário existente precisa de um jti único e não nulo
DO $$
BEGIN
  IF current_setting('server_version_num')::int >= 130000 THEN
    EXECUTE 'UPDATE users SET jti = gen_random_uuid()::text WHERE jti IS NULL';
  ELSE
    UPDATE users
       SET jti = md5(random()::text || clock_timestamp()::text || id::text)
     WHERE jti IS NULL;
  END IF;
END
$$;

-- 3) NOT NULL (no-op se já estiver assim)
ALTER TABLE users ALTER COLUMN jti SET NOT NULL;

-- 4) Índice único usado pelo JTIMatcher (User.find_by(jti: ...))
CREATE UNIQUE INDEX IF NOT EXISTS index_users_on_jti ON users (jti);

-- 5) Registra a migration que já existe no repositório, para o banco ficar igual
--    ao db/schema.rb e não ser reexecutada em deploys futuros.
INSERT INTO schema_migrations (version)
VALUES ('20230407180345')
ON CONFLICT (version) DO NOTHING;

COMMIT;

-- Conferência (deve retornar 0 linhas e o índice criado):
--   SELECT count(*) FROM users WHERE jti IS NULL;
--   \d users
