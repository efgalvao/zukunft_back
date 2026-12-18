# README

This README would normally document whatever steps are necessary to get the
application up and running.

## Seed de desenvolvimento

O seed de desenvolvimento recria um ambiente completo e determinístico (sem
FactoryBot) para explorar a API:

```bash
bin/rails db:seed
```

Atenção: o seed **apaga os dados do ambiente atual** antes de semear. A
implementação fica em `db/seeds/demo.rb` (`DemoSeed`), e `db/seeds.rb` é apenas
o runner.

O que é criado:

* Usuário demo `dev@zukunft.com.br` (senha `123456`) com:
  * contas `Conta Corrente` e `Reserva de Emergência` (savings), `Corretora`
    (broker) e `Cartão de Crédito` (card);
  * 13 categorias de receita/despesa/investimento;
  * 6 meses de histórico cronológico (5 meses fechados + mês corrente, sempre
    limitado a "hoje", sem lançamentos futuros) de receitas, despesas,
    transferências entre contas, compras no cartão e pagamento da fatura do mês
    anterior;
  * 5 investimentos (Tesouro Selic e CDB em renda fixa, PETR4, HGLG11 e IVVB11 em
    renda variável) com aportes mensais, marcação a mercado (`positions`),
    proventos (dividendos/JCP) e um resgate;
  * financiamento de 48 parcelas com 6 pagamentos já registrados;
  * metas de classe de ativo (renda fixa 45%, ações 25%, FIIs 20%, ações
    internacionais 10%);
  * `account_reports`, `monthly_investments_reports` e `user_reports` (5 meses
    fechados) coerentes entre si. O relatório do mês corrente é gerado sob
    demanda pelo dashboard, como em produção.
* Usuário `isolado@zukunft.com.br` (senha `123456`) com uma única conta e uma
  única categoria, útil para validar respostas `404` de isolamento entre
  usuários.

Todos os registros são criados através dos services (`Accounts::Create`,
`Transactions::RequestBuilder`, `Transferences::ProcessRequest`,
`Negotiations::ProcessNegotiationRequest`, `Positions::Create`,
`Dividends::Create`, `InterestOnEquities::Create`, `Invoices::ProcessPayment`,
`Financings::Create`, `Payments::Create`, `Portfolio::CreateTarget`), então
saldos e relatórios ficam consistentes como se os dados tivessem vindo da API.

O seed pode ser executado repetidamente: ele limpa a base antes de recriar tudo.

### Variáveis de ambiente das categorias

Alguns services usam variáveis de ambiente para categorizar receitas:

```bash
# categorias de receita (usadas pelo orçamento ideal e por resgates)
INCOMES_CATEGORIES_IDS=8,6,7
```

Proventos (dividendos e juros sobre capital próprio) não dependem mais de
variável de ambiente: são resolvidos pela categoria do usuário com
`kind = earning` (adotando uma categoria existente pelo nome, como
`Rendimentos`/`Proventos`, ou criando `Proventos` automaticamente).

O seed define essa variável apenas durante a execução e imprime os ids gerados
no final. Copie-os para o `.env` para que a API use as mesmas categorias do
usuário demo.

## Dependências Node (geração de PDF)

O endpoint `GET /api/v1/download_month_report` converte HTML em PDF com o gem
[grover](https://github.com/Studiosity/grover), que delega a renderização ao
[Puppeteer](https://pptr.dev/) (Node.js + Chromium). Por isso a aplicação tem um
`package.json` na raiz com `puppeteer` fixado em `24.40.0` (versão que usa o
Chromium `146.0.7680.153`).

Instalação:

```bash
# requer Node.js >= 18 no PATH (usado pelo js_runtime_bin do Grover, `node`)
npm install
```

O `npm install` baixa o Chromium para `~/.cache/puppeteer` (ou para o diretório
apontado por `PUPPETEER_CACHE_DIR`). Se o ambiente não puder baixar o browser,
instale-o previamente e rode o `npm install` com
`PUPPETEER_SKIP_DOWNLOAD=true`, garantindo que o Chromium esteja disponível no
cache. O diretório `node_modules/` não é versionado.

Depois de instalar, a geração de PDF pode ser validada com:

```bash
bin/rails runner 'File.binwrite("/tmp/grover_check.pdf", Grover.new("<h1>ok</h1>").to_pdf)'
```

Ambientes que rodam a API (inclusive CI) precisam de `node`, `npm` e dos
pacotes Node instalados; os request specs de `download_month_report` fazem stub
do `Grover`, portanto não exigem o browser.

## Deploy (Docker / Railway)

A imagem de produção é construída pelo `Dockerfile` (Ruby 3.2.10 sobre Debian
slim, com PostgreSQL client, Node 18 e Chromium do sistema para o Grover). O
`railway.json` apenas aponta o builder para o `Dockerfile`; o deploy acontece no
push para a branch `main`.

A base é Debian (glibc) e não Alpine: o `Gemfile.lock` declara somente a
plataforma `x86_64-linux`, então as gems nativas vêm pré-compiladas para glibc.

### Variáveis de ambiente obrigatórias

| Variável | Descrição |
| --- | --- |
| `DATABASE_URL` **ou** `PGHOST`/`PGPORT`/`PGUSER`/`PGPASSWORD`/`PGDATABASE` | conexão com o PostgreSQL (o plugin Postgres do Railway injeta as `PG*`; `DB_*` também é aceito) |
| `JWT_SECRET_KEY` | chave usada pelo devise-jwt para assinar os tokens; sem ela o login falha |
| `SECRET_KEY_BASE` **ou** `RAILS_MASTER_KEY` | segredo do Rails (`credentials.yml.enc` exige a master key) |
| `INCOMES_CATEGORIES_IDS` | usada pelos services de categorização de receita/resgate (ver seção do seed) |

`PORT` é definida pela plataforma e lida pelo `config/puma.rb`. O `entrypoint.sh`
valida as variáveis acima e aborta o boot com mensagem explícita se faltar
alguma, em vez de subir e falhar no primeiro login.

### Banco de dados no boot

O `entrypoint.sh` roda `bundle exec rails db:prepare` antes de iniciar o servidor:
cria o banco quando necessário e aplica as migrations pendentes. As migrations
deste repositório são **idempotentes** (`table_exists?`/`column_exists?` antes de
cada DDL), portanto também regularizam bancos legados com `schema_migrations`
fora de sincronia, sem `PG::DuplicateTable`.

### Build e execução local

```bash
docker build -t zukunft_back .

docker run --rm -p 3000:3000 \
  -e DATABASE_URL="postgres://my_user:my_password@host.docker.internal:5432/zukunft_prod" \
  -e JWT_SECRET_KEY="sua_chave" \
  -e SECRET_KEY_BASE="$(openssl rand -hex 64)" \
  zukunft_back
```

O container **não** baixa o Chromium do Puppeteer (`PUPPETEER_SKIP_DOWNLOAD=true`):
usa o `/usr/bin/chromium` da imagem, apontado por `PUPPETEER_EXECUTABLE_PATH` e
lido no `config/initializers/grover.rb`, que também passa `--no-sandbox` e
`--disable-dev-shm-usage` (necessários para rodar como root em container). Se o
Chromium morrer por falta de memória em instâncias pequenas, acrescente
`--single-process` à lista de `launch_args`.

### Bancos criados antes da migration de `jti`

Bancos gerados a partir de um schema antigo não têm a coluna `users.jti`. Neles o
`POST /login` responde `500 NameError (undefined local variable or method 'jti')`.
Para regularizar sem perder dados, rode uma única vez (o script é idempotente):

```bash
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/fixes/20261211_add_users_jti.sql
```

O script adiciona a coluna, preenche um `jti` único por usuário, cria o índice
único `index_users_on_jti` e registra a versão `20230407180345` em
`schema_migrations`, deixando o banco igual ao `db/schema.rb`.
