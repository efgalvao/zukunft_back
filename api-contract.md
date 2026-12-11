# API Contract - Categorias, Contas e Transações (Fatia 2 e Fatia 3)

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
