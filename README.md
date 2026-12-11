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
# categoria de proventos (dividendos e juros sobre capital próprio)
EARNING_CATEGORY_ID=8
```

O seed define esses valores apenas durante a execução e imprime os ids gerados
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
