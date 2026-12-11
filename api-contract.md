# API Contract - Categorias, Contas, Transações, Cartões, Faturas, Transferências, Financiamentos e Pagamentos (Fatias 2 a 6)

## Visão Geral
Esta seção documenta a API REST para gerenciamento de **Categorias**, **Contas** e **Transações** do sistema Zukunft.

## Base URL
`/api/v1`

## Autenticação
Todos os endpoints exigem autenticação via token JWT ou sessão fornecida pelo Devise no header da requisição:
```http
Authorization: Bearer <seu_token_jwt>
```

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

