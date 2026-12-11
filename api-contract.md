# API Contract - Categorias, Contas, Transações, Cartões, Faturas, Transferências, Financiamentos, Pagamentos, Investimentos, Portfólio, Arquivos e Home / Relatórios (Fatias 2 a 9)

## Visão Geral
Esta seção documenta a API REST para gerenciamento de **Categorias**, **Contas** e **Transações** do sistema Zukunft.

## Base URL
`/api/v1`

## Autenticação
Todos os endpoints exigem autenticação via token JWT ou sessão fornecida pelo Devise no header da requisição:
```http
Authorization: Bearer <seu_token_jwt>
```

## 0. Autenticação (Login / Logout)

O login/logout é feito pelo Devise, **fora** do prefixo `/api/v1`. A chave de autenticação é o **`username`** (`config.authentication_keys = [:username]` em `config/initializers/devise.rb`), não o e-mail. O sucesso devolve um JWT no header `Authorization` (`Bearer <token>`, validade de 1 dia); o `jti` do token é a coluna `users.jti` (`Devise::JWT::RevocationStrategies::JTIMatcher`).

### 1. Login
- **Método**: `POST`
- **URL**: `/login`
- **Headers**: `Content-Type: application/json`
- **Request Body**:
  ```json
  { "user": { "username": "maria", "password": "123456" } }
  ```
- **Response Success (200 OK)**:
  ```http
  Authorization: Bearer eyJhbGciOiJIUzI1NiJ9...
  ```
  ```json
  {
    "status": { "code": 200, "message": "Login realizado com sucesso." },
    "user": { "id": 1, "name": "Maria Silva", "email": "maria@example.com" }
  }
  ```
- **Response Error (401 Unauthorized)** — username inexistente ou senha inválida:
  ```json
  { "error": "Username ou senha inválidos." }
  ```
- **Response Error (500 Internal Server Error)** — quando a coluna `users.jti` não existe no banco (`NameError (undefined local variable or method 'jti')`). A regularização está em `db/fixes/20261211_add_users_jti.sql`.

### 2. Logout
- **Método**: `DELETE`
- **URL**: `/logout`
- **Headers**:
  ```http
  Authorization: Bearer <seu_token_jwt>
  ```
- **Response Success (200 OK)**:
  ```json
  { "status": 200, "message": "Logout realizado com sucesso." }
  ```
- **Response Error (401 Unauthorized)** — token ausente, inválido ou já revogado:
  ```json
  { "status": 401, "message": "Sessão não encontrada." }
  ```
- **Efeito colateral**: o token enviado é revogado (o `users.jti` é rotacionado), portanto não pode ser reutilizado.

---

## 1. Categorias

### 1. Listar Categorias
- **Método**: `GET`
- **URL**: `/api/v1/categories`
- **Response Success (200 OK)**:
  ```json
  [
    {
      "id": "1",
      "type": "category",
      "attributes": {
        "id": 1,
        "name": "Alimentação"
      }
    }
  ]
  ```

### 2. Criar Categoria
- **Método**: `POST`
- **URL**: `/api/v1/categories`
- **Request Body**: `{"category": {"name": "Lazer"}}`
- **Response Success (201 Created)**: (Categoria criada)

### 3. Exibir Categoria
- **Método**: `GET`
- **URL**: `/api/v1/categories/:id`
- **Response Success (200 OK)**: (Categoria detalhada)

### 4. Atualizar Categoria
- **Método**: `PATCH` / `PUT`
- **URL**: `/api/v1/categories/:id`
- **Request Body**: `{"category": {"name": "Lazer e Cultura"}}`
- **Response Success (200 OK)**: (Categoria atualizada)

### 5. Remover Categoria
- **Método**: `DELETE`
- **URL**: `/api/v1/categories/:id`
- **Response Success (204 No Content)**: *(Sem corpo)*

---

## 2. Contas (Accounts)

### 1. Listar Contas
- **Método**: `GET`
- **URL**: `/api/v1/accounts`
- **Response Success (200 OK)**:
  ```json
  [
    {
      "id": "1",
      "type": "account",
      "attributes": {
        "name": "Conta Corrente",
        "user_id": 1,
        "account_type": "Account::Savings",
        "balance": "1500.00"
      }
    }
  ]
  ```
- **Response Error (401 Unauthorized)**: `{"error": "You need to sign in or sign up before continuing."}`

### 2. Criar Conta
- **Método**: `POST`
- **URL**: `/api/v1/accounts`
- **Request Body**:
  ```json
  {
    "account": {
      "name": "Investimentos",
      "type": "Account::Broker"
    }
  }
  ```
- **Response Success (201 Created)**:
  ```json
  {
    "id": "2",
    "type": "account",
    "attributes": {
      "name": "Investimentos",
      "user_id": 1,
      "account_type": "Account::Broker",
      "balance": "0.00"
    }
  }
  ```
- **Response Error (422 Unprocessable Entity)**: `{"name": ["can't be blank"]}`

### 3. Exibir Conta
- **Método**: `GET`
- **URL**: `/api/v1/accounts/:id`
- **Response Success (200 OK)**: (Objeto Account serializado)
- **Response Error (404 Not Found)**: `{"error": "Not Found"}`

### 4. Atualizar Conta
- **Método**: `PATCH` / `PUT`
- **URL**: `/api/v1/accounts/:id`
- **Request Body**: `{"account": {"name": "Nova Conta", "type": "Account::Savings"}}`
- **Response Success (200 OK)**: (Objeto Account serializado)
- **Response Error (422 / 404)**

### 5. Remover Conta
- **Método**: `DELETE`
- **URL**: `/api/v1/accounts/:id`
- **Response Success (204 No Content)**

### 6. Consolidar Relatório da Conta
- **Método**: `POST`
- **URL**: `/api/v1/accounts/:id/consolidate_report`
- **Request Body**: `{"date": "2026-12-11"}` (opcional)
- **Response Success (200 OK)**: (Objeto AccountReport serializado com saldos e totais do mês)

---

## 3. Transações (Transactions)

### 1. Listar Transações de uma Conta
- **Método**: `GET`
- **URL**: `/api/v1/accounts/:account_id/transactions`
- **Query Params**: `future=true` (opcional)
- **Response Success (200 OK)**: Lista de transações serializadas.

### 2. Criar Transação
- **Método**: `POST`
- **URL**: `/api/v1/accounts/:account_id/transactions`
- **Request Body**:
  ```json
  {
    "transaction": {
      "title": "Supermercado",
      "category_id": 1,
      "amount": "150.50",
      "type": "Transaction::Expense",
      "date": "2026-12-11",
      "group": "custos_fixos",
      "recurrence": "one_time",
      "kind": "outflow"
    }
  }
  ```
- **Response Success (201 Created)**: Transação serializada.
- **Response Error (422 Unprocessable Entity)**: `{"error": "Title can't be blank"}`

### 3. Atualizar Transação
- **Método**: `PATCH` / `PUT`
- **URL**: `/api/v1/accounts/:account_id/transactions/:id`
- **Request Body**: `{"transaction": {"title": "Supermercado Extra"}}`
- **Response Success (200 OK)**: Transação atualizada serializada.

### 4. Antecipar Parcelas de Transação
- **Método**: `POST`
- **URL**: `/api/v1/accounts/:account_id/transactions/:id/anticipate`
- **Request Body**:
  ```json
  {
    "anticipate_transaction": {
      "anticipate_date": "2027-01-11"
    }
  }
  ```
- **Response Success (200 OK)**: Transação antecipada serializada.

---

## 4. Cartões e Faturas

Cartões são contas do tipo `Account::Card` (tabela `accounts`). Todas as rotas exigem `authenticate_user!` e são
filtradas por `current_user`: cartão de outro usuário (ou `sender_id` de outro usuário) responde `404 Not Found`.

### 1. Listar Cartões
- **Método**: `GET`
- **URL**: `/api/v1/cards`
- **Response Success (200 OK)**:
  ```json
  [
    {
      "id": "3",
      "type": "card",
      "attributes": {
        "name": "Cartão Nubank",
        "user_id": 1,
        "updated_at": "2026-12-11T14:39:09.533Z",
        "account_type": "Account::Card",
        "balance": "0.00"
      }
    }
  ]
  ```
- **Observações**: retorna apenas cartões do `current_user` (contas do tipo `Account::Card`), ordenados por `name`.
  O atributo `expenses_by_category` existe **somente** no `show`.
- **Response Error (401 Unauthorized)**: `{"error": "You need to sign in or sign up before continuing."}`

### 2. Criar Cartão
- **Método**: `POST`
- **URL**: `/api/v1/cards`
- **Request Body**:
  ```json
  {
    "card": {
      "name": "Cartão Nubank"
    }
  }
  ```
- **Observações**: `type` é fixado em `Account::Card` (valores enviados são ignorados) e `user_id` é injetado do
  `current_user`. Um `account_report` inicial do mês corrente é criado junto com o cartão.
- **Response Success (201 Created)**:
  ```json
  {
    "id": "4",
    "type": "card",
    "attributes": {
      "name": "Cartão Nubank",
      "user_id": 1,
      "updated_at": "2026-12-11T14:39:23.640Z",
      "account_type": "Account::Card",
      "balance": "0.00"
    }
  }
  ```
- **Response Error (422 Unprocessable Entity)**: `{"name": ["can't be blank"]}` (nome vazio) ou
  `{"name": ["já está em uso"]}` (nome duplicado para o mesmo usuário)
- **Response Error (401 Unauthorized)**

### 3. Exibir Cartão (detalhes + despesas por categoria)
- **Método**: `GET`
- **URL**: `/api/v1/cards/:id`
- **Response Success (200 OK)**:
  ```json
  {
    "id": "3",
    "type": "card",
    "attributes": {
      "name": "Cartão Nubank",
      "user_id": 1,
      "updated_at": "2026-12-11T14:39:09.533Z",
      "account_type": "Account::Card",
      "balance": "150.00",
      "expenses_by_category": {
        "Alimentação": "100.00",
        "Transporte": "50.00"
      }
    }
  }
  ```
- **Observações**: `expenses_by_category` é um objeto `{ "<nome da categoria>": "<total>" }` com o total de
  `Transaction::Expense` do cartão no **mês corrente**, calculado por `Reports::FetchExpensesByCategory`.
  Os valores são strings com 2 casas decimais e o objeto vem vazio (`{}`) quando não há despesas no mês.
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (cartão inexistente, de outro usuário ou que não é
  um cartão)
- **Response Error (401 Unauthorized)**

### 4. Atualizar Cartão
- **Método**: `PATCH` / `PUT`
- **URL**: `/api/v1/cards/:id`
- **Request Body**: `{"card": {"name": "Cartão Nubank Platinum"}}`
- **Response Success (200 OK)**: (objeto Cartão serializado, com `account_type: "Account::Card"`)
- **Response Error (422 Unprocessable Entity)**: `{"name": ["can't be blank"]}` (ou `{"name": ["já está em uso"]}`)
- **Response Error (404 Not Found)**: `{"error": "Not Found"}`
- **Response Error (401 Unauthorized)**

### 5. Remover Cartão
- **Método**: `DELETE`
- **URL**: `/api/v1/cards/:id`
- **Response Success (204 No Content)**: *(sem corpo)*
- **Response Error (404 Not Found)**: `{"error": "Not Found"}`
- **Response Error (401 Unauthorized)**

### 6. Pagar Fatura do Cartão
- **Método**: `POST`
- **URL**: `/api/v1/cards/:card_id/invoice`
- **Request Body**:
  ```json
  {
    "invoice": {
      "sender_id": 1,
      "amount": "100.00",
      "date": "2026-12-11"
    }
  }
  ```
- **Observações**:
  - `receiver_id` é **derivado de `:card_id`**; se for enviado no payload é ignorado (não é possível pagar a fatura
    de um cartão de outro usuário por payload).
  - `date` é opcional (default: data atual).
  - Processamento via `Invoices::ProcessPayment`: cria 2 `Transaction::InvoicePayment` (saída de `sender_id` e
    entrada no cartão) e atualiza os saldos das duas contas.
- **Response Success (201 Created)**: (transação de entrada no cartão, serializada)
  ```json
  {
    "id": "42",
    "type": "transaction",
    "attributes": {
      "id": 42,
      "title": "Pagamento de fatura",
      "account_id": 3,
      "category_id": null,
      "amount": "100.0",
      "type": "Transaction::InvoicePayment",
      "date": "2026-12-11",
      "group": null
    }
  }
  ```
- **Response Error (422 Unprocessable Entity)**:
  - `{"error": "Sender can't be blank"}` (`sender_id` ausente)
  - `{"error": "Amount must be greater than 0"}` (`amount` vazio, não numérico ou menor/igual a zero)
  - `{"error": "Unable to process invoice payment"}` (falha ao processar o pagamento)
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (cartão de outro usuário/inexistente ou conta
  pagadora `sender_id` de outro usuário/inexistente)
- **Response Error (401 Unauthorized)**

---

## 5. Transferências

### 1. Listar Transferências
- **Método**: `GET`
- **URL**: `/api/v1/transferences`
- **Observações**: retorna apenas as transferências do `current_user`, ordenadas por `date` **decrescente**
  (mais recentes primeiro).
- **Response Success (200 OK)**:
  ```json
  [
    {
      "id": "7",
      "type": "transference",
      "attributes": {
        "sender_id": 1,
        "receiver_id": 2,
        "user_id": 1,
        "date": "2026-12-11",
        "amount": "100.00",
        "sender_name": "Conta Corrente",
        "receiver_name": "Poupança"
      }
    }
  ]
  ```
- **Response Error (401 Unauthorized)**: `{"error": "You need to sign in or sign up before continuing."}`

### 2. Criar Transferência
- **Método**: `POST`
- **URL**: `/api/v1/transferences`
- **Request Body**:
  ```json
  {
    "transference": {
      "sender_id": 1,
      "receiver_id": 2,
      "amount": "100.00",
      "date": "2026-12-11"
    }
  }
  ```
- **Observações**:
  - `user_id` é injetado do `current_user` (valores enviados no payload são ignorados).
  - `sender_id` e `receiver_id` precisam existir **e pertencer ao `current_user`** (caso contrário `404`).
  - `date` é opcional (default: data atual).
  - Processamento via `Transferences::ProcessRequest`: cria 2 `Transaction::Transference` (saída na conta
    `sender_id` e entrada na conta `receiver_id`) e atualiza o saldo das duas contas.
- **Response Success (201 Created)**:
  ```json
  {
    "id": "8",
    "type": "transference",
    "attributes": {
      "sender_id": 1,
      "receiver_id": 2,
      "user_id": 1,
      "date": "2026-12-11",
      "amount": "100.00",
      "sender_name": "Conta Corrente",
      "receiver_name": "Poupança"
    }
  }
  ```
- **Response Error (422 Unprocessable Entity)**:
  - `{"error": "Amount must be greater than 0"}` (`amount` vazio, não numérico ou menor/igual a zero)
  - `{"error": "Accounts must be different"}` (`sender_id` igual a `receiver_id`)
  - `{"error": "Sender can't be blank"}` (`sender_id` ausente)
  - `{"error": "Receiver can't be blank"}` (`receiver_id` ausente)
  - `{"error": "Unable to process transference"}` (falha ao processar a transferência)
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (conta `sender_id`/`receiver_id` inexistente ou
  de outro usuário)
- **Response Error (401 Unauthorized)**

---

## 6. Financiamentos e Pagamentos

Todos os endpoints são filtrados por `current_user`: um financiamento (ou pagamento) de outro usuário responde
`404 Not Found`. Sem autenticação a resposta é `401 Unauthorized` com
`{"error": "You need to sign in or sign up before continuing."}`.

Valores monetários são serializados como **string** com 2 casas decimais (ex.: `"1500.00"`) e `payment_date` no
formato `"YYYY-MM-DD"`. **Não são calculados totais/saldos** (valor pendente, juros pagos, parcelas pendentes etc.);
a API expõe apenas os dados cadastrados.

### 1. Listar Financiamentos
- **Método**: `GET`
- **URL**: `/api/v1/financings`
- **Observações**: retorna apenas os financiamentos do `current_user`, sem os pagamentos.
- **Response Success (200 OK)**:
  ```json
  [
    {
      "id": "1",
      "type": "financing",
      "attributes": {
        "name": "Financiamento da casa",
        "installments": 240,
        "user_id": 1,
        "borrowed_value": "150000.00"
      }
    }
  ]
  ```
- **Response Error (401 Unauthorized)**

### 2. Detalhar Financiamento
- **Método**: `GET`
- **URL**: `/api/v1/financings/:id`
- **Observações**: inclui os pagamentos do financiamento, ordenados por `payment_date` **decrescente**.
- **Response Success (200 OK)**:
  ```json
  {
    "id": "1",
    "type": "financing",
    "attributes": {
      "name": "Financiamento da casa",
      "installments": 240,
      "user_id": 1,
      "borrowed_value": "150000.00",
      "payments": [
        {
          "id": "10",
          "type": "payment",
          "attributes": {
            "financing_id": 1,
            "ordinary": true,
            "parcel": 1,
            "paid_parcels": 1,
            "payment_date": "2026-12-11",
            "amortization": "500.00",
            "interest": "1500.00",
            "insurance": "50.00",
            "fees": "25.00",
            "adjustment": "0.00",
            "monetary_correction": "0.00"
          }
        }
      ]
    }
  }
  ```
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (inexistente ou de outro usuário)
- **Response Error (401 Unauthorized)**

### 3. Criar Financiamento
- **Método**: `POST`
- **URL**: `/api/v1/financings`
- **Request Body**:
  ```json
  {
    "financing": {
      "name": "Financiamento da casa",
      "borrowed_value": "150000.00",
      "installments": 240
    }
  }
  ```
- **Observações**: `user_id` é injetado do `current_user` (valores enviados no payload são ignorados).
- **Response Success (201 Created)**: (financiamento serializado, mesmo formato do item 1)
- **Response Error (422 Unprocessable Entity)**:
  - `{"name": ["não pode ficar em branco"]}` (`name` ausente/vazio)
  - `{"installments": ["não é um número"]}` (`installments` vazio ou não numérico)
  - `{"installments": ["deve ser maior ou igual a 0"]}` (`installments` negativo)
- **Response Error (401 Unauthorized)**

### 4. Atualizar Financiamento
- **Método**: `PATCH` (ou `PUT`)
- **URL**: `/api/v1/financings/:id`
- **Request Body**: `{"financing": {"name": "Novo nome", "borrowed_value": "140000.00", "installments": 200}}`
- **Observações**: apenas os campos enviados são alterados.
- **Response Success (200 OK)**: (financiamento atualizado, mesmo formato do item 1)
- **Response Error (422 Unprocessable Entity)**: mesmos casos do item 3
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (inexistente ou de outro usuário)
- **Response Error (401 Unauthorized)**

### 5. Remover Financiamento
- **Método**: `DELETE`
- **URL**: `/api/v1/financings/:id`
- **Observações**: remove também todos os pagamentos do financiamento (`dependent: :destroy`).
- **Response Success (204 No Content)**
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (inexistente ou de outro usuário)
- **Response Error (401 Unauthorized)**


### 6. Criar Pagamento
- **Método**: `POST`
- **URL**: `/api/v1/financings/:financing_id/payments`
- **Request Body** (campos monetários são opcionais; default `"0.00"`):
  ```json
  {
    "payment": {
      "ordinary": true,
      "paid_parcels": 1,
      "payment_date": "2026-12-11",
      "amortization": "500.00",
      "interest": "1500.00",
      "insurance": "50.00",
      "fees": "25.00",
      "adjustment": "0.00",
      "monetary_correction": "0.00"
    }
  }
  ```
- **Observações**:
  - `ordinary` é opcional (default `true`).
  - `paid_parcels` é opcional (default `1`).
  - `payment_date` é opcional (default: data atual).
  - `parcel` **não é aceito** no payload: em pagamentos `ordinary` é calculado como o próximo número de parcela
    (`última parcela ordinary + 1`, começando em `1`); em pagamentos não `ordinary` é `0`.
  - O financiamento precisa existir **e pertencer ao `current_user`** (caso contrário `404`).
- **Response Success (201 Created)**: (pagamento serializado, mesmo formato do item 2)
- **Response Error (422 Unprocessable Entity)**:
  - `{"paid_parcels": ["deve ser maior ou igual a 0"]}` (`paid_parcels` negativo)
  - `{"paid_parcels": ["não é um número"]}` (`paid_parcels` não numérico)
  - `{"payment_date": ["não pode ficar em branco"]}` (`payment_date` vazia/inválida)
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (financiamento inexistente ou de outro usuário)
- **Response Error (401 Unauthorized)**

### 7. Atualizar Pagamento
- **Método**: `PATCH` (ou `PUT`)
- **URL**: `/api/v1/financings/:financing_id/payments/:id`
- **Request Body**: `{"payment": {"amortization": "600.00", "interest": "1400.00"}}`
- **Observações**: apenas os campos enviados são alterados; os demais mantêm o valor atual. `parcel` não é aceito.
- **Response Success (200 OK)**: (pagamento atualizado, mesmo formato do item 2)
- **Response Error (422 Unprocessable Entity)**: mesmos casos do item 6
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (financiamento/pagamento inexistente, de outro
  usuário ou pagamento pertencente a outro financiamento)
- **Response Error (401 Unauthorized)**

### 8. Remover Pagamento
- **Método**: `DELETE`
- **URL**: `/api/v1/financings/:financing_id/payments/:id`
- **Response Success (204 No Content)**
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (financiamento/pagamento inexistente, de outro
  usuário ou pagamento pertencente a outro financiamento)
- **Response Error (401 Unauthorized)**


---

## 7. Investimentos e Portfólio

Todos os endpoints são filtrados por `current_user`: um investimento de outro usuário (ou qualquer coleção aninhada
dele) responde `404 Not Found`. Sem autenticação a resposta é `401 Unauthorized` com
`{"error": "You need to sign in or sign up before continuing."}`.

### Enums e convenções
- `kind` (classe do ativo): `stock`, `fii`, `reit`, `fixed`, `fixed_international`, `stock_international`, `crypto`, `other`.
- `bucket`: `emergency`, `freedom`, `cash`.
- `investment_type` (STI): `Investments::FixedInvestment` ou `Investments::VariableInvestment`.
- `asset_class`: `fixed` ou `variable` (derivado do STI, não é editável).
- Tipos de negociação: `buy`, `sell` e `liquidation`; o payload de criação aceita `buy`, `sell` ou `liquidate`.
- Valores monetários e percentuais são **strings decimais com 2 casas** (`"1234.50"`, `"12.34"`), sem símbolo de moeda
  e sem separador de milhar.
- Datas em ISO 8601 (`"2026-12-11"`).
- O payload de criação/atualização de investimento aceita `type` (`"FixedInvestment"` ou `"VariableInvestment"`)
  apenas na **criação**; o STI não é alterável no `update`.

### 1. Listar Investimentos
- **Método**: `GET`
- **URL**: `/api/v1/investments`
- **Observações**: retorna apenas os investimentos das contas do `current_user` com `released: false` (liquidados não
  aparecem na listagem, mas continuam acessíveis no detalhe).
- **Response Success (200 OK)**:
  ```json
  [
    {
      "id": "1",
      "type": "investment",
      "attributes": {
        "name": "PETR4",
        "account_id": 1,
        "kind": "stock",
        "bucket": "freedom",
        "released": false,
        "shares_total": 10,
        "investment_type": "Investments::VariableInvestment",
        "display_name": "PETR4",
        "asset_class": "variable",
        "invested_amount": "100.00",
        "current_amount": "15.00",
        "current_price_per_share": "15.00",
        "balance": "150.00",
        "average_price": "10.00"
      },
      "links": { "self": "/api/v1/investments/1" }
    }
  ]
  ```
- **Response Error (401 Unauthorized)**

### 2. Detalhar Investimento
- **Método**: `GET`
- **URL**: `/api/v1/investments/:id`
- **Observações**: devolve os mesmos atributos da listagem acrescidos das coleções aninhadas:
  `negotiations` e `positions` (últimas 5, mais recentes primeiro), `dividends` e `interests_on_equities` (últimos 5),
  `monthly_reports` (últimos 12 meses fechados, em ordem crescente) e `current_month_report` (relatório do mês atual,
  zerado quando ainda não existe). Investimentos liquidados (`released: true`) continuam sendo retornados.
- **Response Success (200 OK)**:
  ```json
  {
    "id": "1",
    "type": "investment",
    "attributes": {
      "name": "PETR4",
      "account_id": 1,
      "kind": "stock",
      "bucket": "freedom",
      "released": false,
      "shares_total": 10,
      "investment_type": "Investments::VariableInvestment",
      "display_name": "PETR4",
      "asset_class": "variable",
      "invested_amount": "100.00",
      "current_amount": "15.00",
      "current_price_per_share": "15.00",
      "balance": "150.00",
      "average_price": "10.00",
      "negotiations": [
        {
          "id": "10",
          "type": "negotiation",
          "attributes": {
            "kind": "buy", "date": "2026-12-11", "shares": 1,
            "negotiable_type": "Investments::Investment", "negotiable_id": 1, "amount": "10.50"
          }
        }
      ],
      "positions": [
        {
          "id": "5",
          "type": "position",
          "attributes": { "date": "2026-12-11", "shares": 10, "amount": "15.00" }
        }
      ],
      "dividends": [
        {
          "id": "3",
          "type": "dividend",
          "attributes": { "date": "2026-12-11", "shares": 10, "amount": "2.50" }
        }
      ],
      "interests_on_equities": [
        {
          "id": "2",
          "type": "interest_on_equity",
          "attributes": { "date": "2026-12-11", "amount": "1.50" }
        }
      ],
      "monthly_reports": [],
      "current_month_report": {
        "reference_date": "2026-12-01",
        "starting_market_value": "0.00",
        "ending_market_value": "0.00",
        "inflow_amount": "0.00",
        "outflow_amount": "0.00",
        "dividends_received": "0.00",
        "accumulated_inflow_amount": "0.00",
        "average_purchase_price": "0.00",
        "monthly_appreciation_value": "0.00",
        "monthly_return_percentage": "0.00",
        "accumulated_return_percentage": "0.00",
        "portfolio_weight_percentage": "0.00",
        "starting_shares": 0,
        "shares_bought": 0,
        "shares_sold": 0,
        "ending_shares": 0
      }
    },
    "links": { "self": "/api/v1/investments/1" }
  }
  ```
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (inexistente ou de outro usuário)
- **Response Error (401 Unauthorized)**


### 3. Criar Investimento
- **Método**: `POST`
- **URL**: `/api/v1/investments`
- **Request Body**:
  ```json
  {
    "investment": {
      "name": "VALE3",
      "account_id": 1,
      "type": "VariableInvestment",
      "invested_amount": "100.00",
      "current_amount": "110.00",
      "shares_total": 10,
      "kind": "stock",
      "bucket": "freedom"
    }
  }
  ```
- **Observações**:
  - `type: "FixedInvestment"` cria um `Investments::FixedInvestment`; qualquer outro valor (ou o campo ausente) cria um
    `Investments::VariableInvestment`.
  - A conta (`account_id`) precisa existir **e pertencer ao `current_user`** (caso contrário `404`).
  - `name` é único por conta.
- **Response Success (201 Created)**: (investimento criado, mesmo formato do item 1)
- **Response Error (422 Unprocessable Entity)**:
  - `{"name": ["não pode ficar em branco"]}` (`name` vazio)
  - `{"name": ["já está em uso"]}` (`name` duplicado na mesma conta)
  - `{"error": "'bitcoin' is not a valid kind"}` (`kind` fora do enum)
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (conta inexistente ou de outro usuário)
- **Response Error (401 Unauthorized)**

### 4. Atualizar Investimento
- **Método**: `PATCH` (ou `PUT`)
- **URL**: `/api/v1/investments/:id`
- **Request Body**: `{"investment": {"name": "PETR4 FII", "current_amount": "18.00"}}`
- **Observações**:
  - Apenas os campos enviados são alterados; campos em branco são ignorados (`compact_blank`).
  - `type` (STI) não é aceito: a troca de classe mudaria as regras de cálculo.
  - Para mover o investimento de conta, o `account_id` precisa pertencer ao `current_user` (caso contrário `404`).
- **Response Success (200 OK)**: (investimento atualizado, mesmo formato do item 1)
- **Response Error (422 Unprocessable Entity)**: `{"name": ["já está em uso"]}` (nome duplicado na mesma conta)
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (investimento/conta inexistente ou de outro usuário)
- **Response Error (401 Unauthorized)**

### 5. Atualizar Cotação
- **Método**: `POST`
- **URL**: `/api/v1/investments/:id/update_quote`
- **Observações**: busca a cotação atual do ticker (`name` do investimento) na BrAPI, grava uma nova `position` com o
  valor recebido e atualiza `current_amount`/`shares_total`. A resposta é o detalhe do investimento (item 2).
- **Response Success (200 OK)**: (investimento detalhado, mesmo formato do item 2)
- **Response Error (422 Unprocessable Entity)**: `{"error": "Ticker XPTO não encontrado ou inválido."}`
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (inexistente ou de outro usuário)
- **Response Error (401 Unauthorized)**

### 6. Liquidar Investimento
- **Método**: `POST`
- **URL**: `/api/v1/investments/:id/liquidate`
- **Observações**: marca o investimento como `released: true`. Ele deixa de aparecer na listagem (item 1), mas continua
  acessível no detalhe (item 2).
- **Response Success (200 OK)**: (investimento liquidado, mesmo formato do item 1, com `"released": true`)
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (inexistente ou de outro usuário)
- **Response Error (401 Unauthorized)**


### 7. Listar Negociações
- **Método**: `GET`
- **URL**: `/api/v1/investments/:investment_id/negotiations`
- **Observações**: retorna no máximo as **5** negociações mais recentes do investimento (`date` decrescente).
  `negotiable_type` é sempre `Investments::Investment` (nome base do STI) e `negotiable_id` é o id do investimento.
- **Response Success (200 OK)**:
  ```json
  [
    {
      "id": "10",
      "type": "negotiation",
      "attributes": {
        "kind": "buy", "date": "2026-12-11", "shares": 1,
        "negotiable_type": "Investments::Investment", "negotiable_id": 1, "amount": "10.50"
      }
    }
  ]
  ```
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (investimento inexistente ou de outro usuário)
- **Response Error (401 Unauthorized)**

### 8. Criar Negociação
- **Método**: `POST`
- **URL**: `/api/v1/investments/:investment_id/negotiations`
- **Request Body**: `{"negotiation": {"kind": "buy", "date": "2026-12-11", "amount": "10.50", "shares": 2, "group": "freedom"}}`
- **Observações**:
  - `kind` aceita `buy` (aporte), `sell` (resgate parcial) ou `liquidate` (resgate total, que também marca o
    investimento como liquidado).
  - `amount` é o valor unitário; em renda variável o valor da transação é `amount * shares`.
  - Cada negociação cria também a transação correspondente na conta do investimento
    (`Transaction::Investment` para `buy`, `Transaction::Redeem` para `sell`/`liquidate`) e atualiza `shares_total`,
    `invested_amount` e `current_amount` do investimento.
  - `group` é opcional e aceita `custos_fixos`, `conforto`, `metas`, `objetivos` (alias de `metas`), `prazeres`,
    `liberdade_financeira`/`freedom` (alias), `conhecimento`.
- **Response Success (201 Created)**: (negociação criada, mesmo formato do item 7)
- **Response Error (422 Unprocessable Entity)**: `{"error": "Tipo de negociação inválido (use buy, sell ou liquidate)"}`
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (investimento inexistente ou de outro usuário)
- **Response Error (401 Unauthorized)**

### 9. Listar Posições
- **Método**: `GET`
- **URL**: `/api/v1/investments/:investment_id/positions`
- **Observações**: retorna no máximo as **5** posições mais recentes (`date` decrescente).
- **Response Success (200 OK)**:
  ```json
  [
    {
      "id": "5",
      "type": "position",
      "attributes": { "date": "2026-12-11", "shares": 10, "amount": "15.00" }
    }
  ]
  ```
- **Response Error (404 Not Found)**: `{"error": "Not Found"}`
- **Response Error (401 Unauthorized)**

### 10. Criar Posição
- **Método**: `POST`
- **URL**: `/api/v1/investments/:investment_id/positions`
- **Request Body**: `{"position": {"date": "2026-12-11", "amount": "12.50", "shares": 10}}`
- **Observações**: grava a posição, atualiza `current_amount`/`shares_total` do investimento e consolida o relatório
  mensal. Quando `date` não é enviada, usa a data atual. `amount` é o valor unitário.
- **Response Success (201 Created)**: (posição criada, mesmo formato do item 9)
- **Response Error (422 Unprocessable Entity)**: `{"error": "invalid date"}` (`date` inválida)
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (investimento inexistente ou de outro usuário)
- **Response Error (401 Unauthorized)**


### 11. Listar Dividendos
- **Método**: `GET`
- **URL**: `/api/v1/investments/:investment_id/dividends`
- **Observações**: retorna no máximo os **5** dividendos mais recentes (`date` decrescente).
- **Response Success (200 OK)**:
  ```json
  [
    {
      "id": "3",
      "type": "dividend",
      "attributes": { "date": "2026-12-11", "shares": 10, "amount": "2.50" }
    }
  ]
  ```
- **Response Error (404 Not Found)**: `{"error": "Not Found"}`
- **Response Error (401 Unauthorized)**

### 12. Criar Dividendo
- **Método**: `POST`
- **URL**: `/api/v1/investments/:investment_id/dividends`
- **Request Body**: `{"dividend": {"date": "2026-12-11", "amount": "2.50", "shares": 10}}`
- **Observações**:
  - `amount` é o valor por cota; o valor creditado é `amount * shares`.
  - Também cria a transação de entrada (`Transaction::Income`) na conta do investimento, usando a categoria de
    proventos configurada (`EARNING_CATEGORY_ID`), e consolida o relatório mensal.
  - Quando `date` não é enviada, usa a data atual.
  - O modelo de dividendo não possui validações de domínio, por isso este endpoint não possui caso de `422`.
- **Response Success (201 Created)**: (dividendo criado, mesmo formato do item 11)
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (investimento inexistente ou de outro usuário)
- **Response Error (401 Unauthorized)**

### 13. Listar Juros sobre Capital Próprio
- **Método**: `GET`
- **URL**: `/api/v1/investments/:investment_id/interest_on_equities`
- **Observações**: retorna no máximo os **5** lançamentos mais recentes (`date` decrescente).
- **Response Success (200 OK)**:
  ```json
  [
    {
      "id": "2",
      "type": "interest_on_equity",
      "attributes": { "date": "2026-12-11", "amount": "1.50" }
    }
  ]
  ```
- **Response Error (404 Not Found)**: `{"error": "Not Found"}`
- **Response Error (401 Unauthorized)**

### 14. Criar Juros sobre Capital Próprio
- **Método**: `POST`
- **URL**: `/api/v1/investments/:investment_id/interest_on_equities`
- **Request Body**: `{"interest_on_equity": {"date": "2026-12-11", "amount": "3.50"}}`
- **Observações**: também cria a transação de entrada (`Transaction::Income`) na conta do investimento e consolida o
  relatório mensal. Quando `date` não é enviada, usa a data atual.
- **Response Success (201 Created)**: (lançamento criado, mesmo formato do item 13)
- **Response Error (422 Unprocessable Entity)**: `{"date": ["não pode ficar em branco"]}` (`date` inválida)
- **Response Error (404 Not Found)**: `{"error": "Not Found"}` (investimento inexistente ou de outro usuário)
- **Response Error (401 Unauthorized)**

### 15. Consultar Metas do Portfólio
- **Método**: `GET`
- **URL**: `/api/v1/portfolio/targets`
- **Observações**:
  - Recurso "singleton" por usuário: o `id` do recurso JSON:API é o `user_id` e o `type` é `portfolio_targets`.
  - `total_patrimony` soma a posição atual (`current_position`) dos investimentos **não liquidados** do usuário.
  - `classes` traz uma entrada por classe de ativo do enum, com o valor alocado (`total_value`), o percentual real
    (`real_percentage`), a meta cadastrada (`target_percentage`, `0.00` quando não há meta) e o desvio
    (`deviation` = real − meta).
  - `targets` lista apenas as metas persistidas do usuário.
- **Response Success (200 OK)**:
  ```json
  {
    "id": "1",
    "type": "portfolio_targets",
    "attributes": {
      "user_id": 1,
      "total_patrimony": "100.00",
      "classes": [
        {
          "kind": "fixed",
          "kind_human": "Renda Fixa nacional",
          "total_value": "100.00",
          "real_percentage": "100.00",
          "target_percentage": "40.00",
          "deviation": "60.00"
        }
      ],
      "targets": [{ "kind": "fixed", "target_percentage": "40.00" }]
    }
  }
  ```
- **Response Error (401 Unauthorized)**

### 16. Criar Metas do Portfólio
- **Método**: `POST`
- **URL**: `/api/v1/portfolio/targets`
- **Request Body** (formato **plano**, chave = `kind` do ativo, valor = percentual):
  ```json
  { "targets": { "fixed": "60", "stock": "40" } }
  ```
- **Observações**:
  - A soma dos percentuais precisa ser **exatamente 100%**.
  - Também é aceito o formato aninhado (`{"targets": {"fixed": {"target_percentage": "60"}}}`).
  - Cada par cria/atualiza (`find_or_initialize_by`) a meta da classe, então o `POST` é idempotente em relação às
    classes enviadas.
- **Response Success (201 Created)**: (relatório atualizado, mesmo formato do item 15)
- **Response Error (422 Unprocessable Entity)**:
  - `{"error": "A soma das metas precisa ser exatamente 100%. (Soma atual: 70.0%)"}` (soma diferente de 100)
  - `{"error": "Classe de ativo inválida: bitcoin"}` (`kind` fora do enum)
- **Response Error (401 Unauthorized)**

### 17. Atualizar Metas do Portfólio
- **Método**: `PATCH` (ou `PUT`)
- **URL**: `/api/v1/portfolio/targets` *(collection, sem `:id`)*
- **Request Body**: `{"targets": {"fixed": "40", "stock": "60"}}`
- **Observações**: mesmas regras do item 16. As metas das classes não enviadas permanecem inalteradas; quando a soma é
  inválida nada é gravado.
- **Response Success (200 OK)**: (relatório atualizado, mesmo formato do item 15)
- **Response Error (422 Unprocessable Entity)**: mesmos casos do item 16
- **Response Error (401 Unauthorized)**

---

## 8. Arquivos (Upload)

### 1. Enviar Arquivo (Extrato, Fatura ou Transferências)
- **Método**: `POST`
- **URL**: `/api/v1/upload`
- **Content-Type**: `multipart/form-data`
- **Headers**:
  ```http
  Authorization: Bearer <seu_token_jwt>
  ```
- **Request Body** (multipart):
  | Campo | Tipo | Obrigatório | Descrição |
  |---|---|---|---|
  | `upload[file]` | arquivo (CSV) | sim | Arquivo CSV do extrato, da fatura ou das transferências |
  | `upload[origin]` | string | sim | Origem do arquivo. Valores válidos: `nu_invoice`, `nu_statement`, `bb_statement`, `ml_statement`, `transference` |
  | `upload[account_id]` | integer | sim, exceto em `transference` | Id de uma conta pertencente ao usuário autenticado |

- **Origens válidas e o que cada uma faz**:
  | `origin` | Parser acionado | Processor acionado | Efeito |
  |---|---|---|---|
  | `nu_invoice` | `Files::Parsers::NuInvoiceCsvParser` | `Files::Processors::TransactionProcessor` | Cria transações da fatura na conta informada |
  | `nu_statement` | `Files::Parsers::NuStatementCsvParser` | `Files::Processors::TransactionProcessor` | Cria transações do extrato na conta informada |
  | `bb_statement` | `Files::Parsers::BbStatementCsvParser` | `Files::Processors::TransactionProcessor` | Cria transações do extrato na conta informada |
  | `ml_statement` | `Files::Parsers::MlStatementCsvParser` | `Files::Processors::TransactionProcessor` | Cria transações do extrato na conta informada |
  | `transference` | `Files::Parsers::TransferenceCsvParser` | `Files::Processors::TransferenceProcessor` | Cria transferências (`sender`/`receiver` identificados pelo **nome** das contas do usuário) |

- **Regras de Negócio**:
  - O processo é delegado a `Files::ProcessFile`, que escolhe o parser e o processor conforme `origin`.
  - `account_id` é obrigatório para todas as origens de extrato/fatura e **opcional** em `transference`.
  - Quando `account_id` é informado, a conta precisa pertencer ao usuário autenticado; caso contrário a resposta é `404`.
  - Registros já existentes (mesma data/valor/conta/tipo) são ignorados, então reenviar o mesmo arquivo não duplica dados.
  - `processed_count` corresponde à quantidade de linhas válidas do arquivo entregues ao processor (linhas de saldo/cabeçalho e duplicadas são descartadas).

- **Exemplo de requisição (curl)**:
  ```bash
  curl -X POST http://localhost:3000/api/v1/upload \
    -H "Authorization: Bearer <seu_token_jwt>" \
    -F "upload[file]=@extrato_bb.csv" \
    -F "upload[origin]=bb_statement" \
    -F "upload[account_id]=12"
  ```

- **Response Success (201 Created)** — extrato bancário (`bb_statement`):
  ```json
  {
    "status": "success",
    "message": "Arquivo enviado com sucesso.",
    "upload": {
      "origin": "bb_statement",
      "account_id": 12,
      "processed_count": 2
    }
  }
  ```

- **Response Success (201 Created)** — transferências (`transference`, sem `account_id`):
  ```json
  {
    "status": "success",
    "message": "Arquivo enviado com sucesso.",
    "upload": {
      "origin": "transference",
      "account_id": null,
      "processed_count": 1
    }
  }
  ```

- **Response Error (422 Unprocessable Entity)**:
  ```json
  { "error": "Arquivo não foi enviado." }
  ```
  ```json
  { "error": "Origem do arquivo não foi informada." }
  ```
  ```json
  { "error": "Origem do arquivo inválida." }
  ```
  ```json
  { "error": "Conta não foi informada." }
  ```
  ```json
  { "error": "O arquivo enviado está malformado." }
  ```
  ```json
  { "error": "Ocorreu um erro ao processar o arquivo." }
  ```

- **Response Error (404 Not Found)** — `account_id` inexistente ou de outro usuário:
  ```json
  { "error": "Not Found" }
  ```

- **Response Error (401 Unauthorized)**


---

## 9. Home / Relatórios

Endpoints de leitura que alimentam a tela inicial (dashboard), os resumos mensais e o download do relatório em PDF. Todos exigem autenticação e devolvem apenas dados do usuário autenticado.

- **Valores monetários**: string decimal com duas casas, sem separador de milhar (`"1234.50"`).
- **Datas**: padrão ISO (`YYYY-MM-DD`).
- **Percentuais / variações**: string decimal com duas casas (`"12.34"`) ou `null` quando não há base de comparação.
- **Período** (`month` / `year`): opcional em `/past_summary` e `/download_month_report`; quando omitido, usa o mês e ano correntes. Valores fora de `1..12` (mês) e `1900..2100` (ano), ou não numéricos, retornam `422`.

### 1. Dados iniciais da Home
- **Método**: `GET`
- **URL**: `/api/v1/home`
- **Headers**:
  ```http
  Authorization: Bearer <seu_token_jwt>
  ```
- **Response Success (200 OK)**:
  ```json
  {
    "user": {
      "id": 1,
      "name": "Maria Silva",
      "username": "maria",
      "email": "maria@example.com"
    },
    "current_period": {
      "month": 12,
      "year": 2026,
      "label": "12/26"
    }
  }
  ```
- **Response Error (401 Unauthorized)**

### 2. Resumo do Dashboard
- **Método**: `GET`
- **URL**: `/api/v1/summary`
- **Headers**:
  ```http
  Authorization: Bearer <seu_token_jwt>
  ```
- **Regras de Negócio**:
  - O relatório consolidado do mês corrente (`user_report`) é recalculado e persistido a cada chamada (mesmo comportamento do dashboard legado).
  - `past_reports` traz até 6 relatórios anteriores (`date < início do mês corrente`), do mais recente para o mais antigo.
  - `expense_by_category` separa `card_expenses` (cartões) de `account_expenses` (contas e corretoras).
  - `investments_allocation_percentual` mantém a estrutura de `Portfolio::CalculatorService` (`total_patrimony` + `classes`).
- **Response Success (200 OK)**:
  ```json
  {
    "user_report": {
      "id": 10,
      "reference": "12/26",
      "date": "2026-12-11",
      "savings": "40522.00",
      "investments": "0.00",
      "total": "40522.00",
      "incomes": "900.00",
      "expenses": "150.00",
      "invested": "0.00",
      "balance": "750.00",
      "card_expenses": "0.00",
      "earnings": "0.00",
      "invoice_payments": "0.00",
      "redeemed": "0.00"
    },
    "past_reports": [
      {
        "id": 9,
        "reference": "11/26",
        "date": "2026-11-30",
        "savings": "39000.00",
        "investments": "0.00",
        "total": "39000.00",
        "incomes": "1000.00",
        "expenses": "400.00",
        "invested": "0.00",
        "balance": "600.00",
        "card_expenses": "100.00",
        "earnings": "0.00",
        "invoice_payments": "0.00",
        "redeemed": "0.00"
      }
    ],
    "past_reports_chart_data": {
      "summary": {
        "total": { "2026-11-30": "39000.00" },
        "savings": { "2026-11-30": "39000.00" },
        "stocks": { "2026-11-30": "0.00" },
        "inflow": { "2026-11-30": "1200.00" }
      },
      "details": {
        "incomes": { "2026-11-30": "1000.00" },
        "expenses": { "2026-11-30": "400.00" },
        "invested": { "2026-11-30": "0.00" },
        "card_expenses": { "2026-11-30": "100.00" }
      }
    },
    "accounts": [
      {
        "id": 1,
        "name": "Conta Corrente",
        "balance": "40522.00",
        "investments": "0.00",
        "total": "40522.00"
      }
    ],
    "cards": [
      {
        "id": 2,
        "name": "Cartão Nubank",
        "month_incomes": "0.00",
        "month_expenses": "320.00",
        "month_balance": "-320.00",
        "card_balance": "1500.00"
      }
    ],
    "expense_by_category": {
      "card_expenses": { "Lazer": "320.00" },
      "account_expenses": { "Custos Fixos": "150.00" }
    },
    "incomes_by_category": {
      "incomes": { "Salário": "900.00" }
    },
    "expenses_by_group": {
      "Metas": "0.00",
      "Conhecimento": "0.00",
      "Liberdade Financeira": "0.00",
      "Custos Fixos": "150.00",
      "Conforto": "0.00",
      "Prazeres": "0.00",
      "Total": "150.00"
    },
    "ideal_expenses_data": {
      "Custos Fixos": "270.00",
      "Conforto": "135.00",
      "Metas": "135.00",
      "Prazeres": "90.00",
      "Liberdade Financeira": "225.00",
      "Conhecimento": "45.00",
      "Total": "900.00"
    },
    "investments_by_bucket": {
      "Reserva de Emergência": {
        "total_invested": "1000.00",
        "total_current": "1050.00",
        "count": 1,
        "bucket": "emergency"
      }
    },
    "investments_allocation_percentual": {
      "total_patrimony": "1050.00",
      "classes": [
        {
          "kind": "fixed",
          "kind_human": "Renda Fixa",
          "total_value": "1050.00",
          "real_percentage": "100.00",
          "target_percentage": "60.00",
          "deviation": "40.00"
        }
      ]
    }
  }
  ```
- **Response Error (401 Unauthorized)**


### 3. Resumo Mensal Detalhado
- **Método**: `GET`
- **URL**: `/api/v1/past_summary`
- **Headers**:
  ```http
  Authorization: Bearer <seu_token_jwt>
  ```
- **Query Params**:
  | Campo | Tipo | Obrigatório | Descrição |
  |---|---|---|---|
  | `month` | integer | não | Mês de referência (`1` a `12`). Default: mês corrente |
  | `year` | integer | não | Ano de referência (`1900` a `2100`). Default: ano corrente |
- **Regras de Negócio**:
  - `summary` é o relatório consolidado (`UserReport`) do período informado; `null` quando não existe relatório salvo para a referência.
  - `category_data` e `group_data` consideram apenas despesas (`Transaction::Expense`) do usuário no período e trazem `percentage` sobre o total de despesas.
  - `charts.categories` / `charts.groups` trazem o mesmo conteúdo em formato de hash (nome → total), pronto para gráficos.
  - Variações (`expenses_variation`, `card_expenses_variation`, `incomes_variation`, `invested_variation`) comparam o período com o mês anterior e retornam `null` quando não há base de comparação.
- **Exemplo de requisição (curl)**:
  ```bash
  curl -X GET "http://localhost:3000/api/v1/past_summary?month=11&year=2026" \
    -H "Authorization: Bearer <seu_token_jwt>"
  ```
- **Response Success (200 OK)**:
  ```json
  {
    "summary": {
      "id": 9,
      "reference": "11/26",
      "date": "2026-11-30",
      "savings": "39000.00",
      "investments": "2000.00",
      "total": "41000.00",
      "incomes": "1000.00",
      "expenses": "400.00",
      "invested": "200.00",
      "balance": "600.00",
      "card_expenses": "100.00",
      "earnings": "0.00",
      "invoice_payments": "0.00",
      "redeemed": "0.00"
    },
    "expenses_variation": "-12.50",
    "card_expenses_variation": null,
    "incomes_variation": "8.00",
    "invested_variation": null,
    "category_data": [
      { "name": "Mercado", "total": "400.00", "percentage": "100.00" }
    ],
    "group_data": [
      { "name": "Custos Fixos", "total": "400.00", "percentage": "100.00" }
    ],
    "charts": {
      "categories": { "Mercado": "400.00" },
      "groups": { "Custos Fixos": "400.00" }
    }
  }
  ```
- **Response Error (422 Unprocessable Entity)** — `month`/`year` inválidos:
  ```json
  { "error": "Período inválido" }
  ```
- **Response Error (401 Unauthorized)**

### 4. Transações do Mês (com filtros)
- **Método**: `GET`
- **URL**: `/api/v1/transactions`
- **Headers**:
  ```http
  Authorization: Bearer <seu_token_jwt>
  ```
- **Query Params** (ambos opcionais, enviados como array `chave[]=valor`):
  | Campo | Tipo | Descrição |
  |---|---|---|
  | `groups[]` | array de string | Grupos das transações (`custos_fixos`, `conforto`, `metas`, `prazeres`, `liberdade_financeira`, `conhecimento`) |
  | `categories[]` | array de integer | Ids de categorias do usuário |
- **Regras de Negócio**:
  - Retorna somente transações das contas do usuário autenticado, do mês corrente, ordenadas por `date` decrescente.
  - Sem filtros, devolve todas as transações do mês; com filtros, aplica `AND` entre grupos e categorias.
  - O formato de resposta é o mesmo JSON:API usado em `GET /api/v1/accounts/:account_id/transactions`.
- **Exemplo de requisição (curl)**:
  ```bash
  curl -X GET "http://localhost:3000/api/v1/transactions?groups[]=custos_fixos&categories[]=3" \
    -H "Authorization: Bearer <seu_token_jwt>"
  ```
- **Response Success (200 OK)**:
  ```json
  [
    {
      "id": "43",
      "type": "transaction",
      "attributes": {
        "id": 43,
        "title": "Aluguel",
        "account_id": 1,
        "category_id": 3,
        "amount": 150.0,
        "type": "Transaction::Expense",
        "date": "2026-12-05",
        "group": "custos_fixos"
      }
    }
  ]
  ```
- **Response Error (401 Unauthorized)**

### 5. Download do Relatório Mensal (PDF)
- **Método**: `GET`
- **URL**: `/api/v1/download_month_report`
- **Headers**:
  ```http
  Authorization: Bearer <seu_token_jwt>
  ```
- **Query Params**:
  | Campo | Tipo | Obrigatório | Descrição |
  |---|---|---|---|
  | `month` | integer | não | Mês do relatório (`1` a `12`). Default: mês corrente |
  | `year` | integer | não | Ano do relatório (`1900` a `2100`). Default: ano corrente |
- **Regras de Negócio**:
  - O HTML de `app/views/home/month_report.html.erb` (layout `app/views/layouts/pdf.html.erb`) é renderizado no servidor e convertido em PDF via `Grover` (Chromium/Puppeteer).
  - O download é servido como anexo (`Content-Disposition: attachment`) com o nome `Resumo_DD_Mês_AAAA.pdf` (ex.: `Resumo_01_Dezembro_2026.pdf`).
  - O header `Content-Disposition` está exposto no CORS (`config/initializers/cors.rb`) para que o frontend possa ler o nome do arquivo.
  - Dependência de runtime: Node.js (>= 18) com `puppeteer` (`24.40.0`, declarado no `package.json` da raiz, instalado via `npm install`) e Chromium disponível no ambiente (`Grover`). Sem isso o endpoint responde erro `500` com `Grover::DependencyError`.
- **Exemplo de requisição (curl)**:
  ```bash
  curl -X GET "http://localhost:3000/api/v1/download_month_report?month=12&year=2026" \
    -H "Authorization: Bearer <seu_token_jwt>" \
    -o resumo.pdf
  ```
- **Response Success (200 OK)**:
  ```http
  Content-Type: application/pdf
  Content-Disposition: attachment; filename="Resumo_01_Dezembro_2026.pdf"
  ```
  Corpo: conteúdo binário do PDF.
- **Response Error (422 Unprocessable Entity)** — `month`/`year` inválidos:
  ```json
  { "error": "Período inválido" }
  ```
- **Response Error (401 Unauthorized)**

