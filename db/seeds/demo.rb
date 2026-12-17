# frozen_string_literal: true

# Seed de desenvolvimento do Zukunft.
#
# Monta um ambiente completo para explorar a API: um usuário demo com 6 meses de
# histórico financeiro (contas, categorias, transações, transferências, cartão e
# fatura, investimentos fixos e variáveis com negociações/posições/proventos,
# financiamento com parcelas, metas de classe de ativo e relatórios mensais) e um
# segundo usuário com uma única conta, útil para validar o isolamento de dados.
#
# Toda a escrita passa pelos services da aplicação (`Accounts::Create`,
# `Transactions::RequestBuilder`, `Negotiations::ProcessNegotiationRequest`,
# `Positions::Create`, `Dividends::Create`, `Invoices::ProcessPayment`, ...) para
# que saldos, relatórios de conta e relatórios mensais de investimento fiquem
# consistentes, exatamente como aconteceria via API.
#
# Uso: bin/rails db:seed
#
# Atenção: apaga os dados existentes do ambiente de desenvolvimento antes de semear.
class DemoSeed
  PASSWORD = '123456'
  HISTORY_MONTHS = 6

  DEMO_USER = {
    name: 'Dev Zukunft',
    username: 'devzukunft',
    email: 'dev@zukunft.com.br'
  }.freeze

  ISOLATED_USER = {
    name: 'Usuário Isolado',
    username: 'isolado',
    email: 'isolado@zukunft.com.br'
  }.freeze

  CATEGORY_NAMES = %w[
    Salário Freelance Rendimentos Moradia Alimentação Transporte
    Saúde Educação Lazer Assinaturas Compras Investimentos Diversos
  ].freeze

  # Categorias especiais do usuário demo (usadas pela resolução de proventos e
  # pelas regras de categorização de importação).
  CATEGORY_KINDS = {
    'Salário' => 'salary',
    'Rendimentos' => 'earning'
  }.freeze

  STARTING_BALANCES = {
    checking: 6_500.to_d,
    emergency: 12_000.to_d,
    broker: 2_000.to_d,
    card: 0.to_d
  }.freeze

  # Receitas mensais da conta corrente. `months` restringe os índices de mês
  # (0 = mais antigo, HISTORY_MONTHS - 1 = mês corrente).
  MONTHLY_INCOMES = [
    { title: 'Salário', category: 'Salário', amount: 9_800.to_d, day: 5, recurrence: 'recurring' },
    { title: 'Freelance de design', category: 'Freelance', amount: 1_450.to_d, day: 20,
      recurrence: 'one_time', months: [1, 3, 5] }
  ].freeze

  # Despesas mensais da conta corrente distribuídas nos grupos do orçamento.
  MONTHLY_EXPENSES = [
    { title: 'Aluguel', category: 'Moradia', group: 'custos_fixos', amount: 2_400.to_d, day: 10,
      recurrence: 'recurring' },
    { title: 'Condomínio', category: 'Moradia', group: 'custos_fixos', amount: 620.to_d, day: 10,
      recurrence: 'recurring' },
    { title: 'Energia elétrica', category: 'Moradia', group: 'custos_fixos', amount: 210.to_d, day: 12,
      recurrence: 'one_time' },
    { title: 'Internet fibra', category: 'Moradia', group: 'custos_fixos', amount: 120.to_d, day: 12,
      recurrence: 'recurring' },
    { title: 'Mercado do mês', category: 'Alimentação', group: 'custos_fixos', amount: 1_050.to_d, day: 15,
      recurrence: 'one_time' },
    { title: 'Plano de saúde', category: 'Saúde', group: 'custos_fixos', amount: 390.to_d, day: 15,
      recurrence: 'recurring' },
    { title: 'Farmácia', category: 'Saúde', group: 'conforto', amount: 95.to_d, day: 18,
      recurrence: 'one_time' },
    { title: 'Combustível e transporte', category: 'Transporte', group: 'custos_fixos', amount: 430.to_d, day: 18,
      recurrence: 'one_time' },
    { title: 'Academia', category: 'Saúde', group: 'conforto', amount: 140.to_d, day: 6,
      recurrence: 'recurring' },
    { title: 'Restaurantes', category: 'Lazer', group: 'prazeres', amount: 340.to_d, day: 22,
      recurrence: 'one_time' },
    { title: 'Streaming e assinaturas', category: 'Assinaturas', group: 'prazeres', amount: 75.to_d, day: 8,
      recurrence: 'recurring' },
    { title: 'Curso de inglês', category: 'Educação', group: 'conhecimento', amount: 190.to_d, day: 8,
      recurrence: 'recurring' },
    { title: 'Livro técnico', category: 'Educação', group: 'conhecimento', amount: 80.to_d, day: 24,
      recurrence: 'one_time', months: [0, 2, 4] }
  ].freeze

  # Despesas do cartão de crédito. A fatura de cada mês é paga no mês seguinte.
  CARD_EXPENSES = [
    { title: 'Mercado (cartão)', category: 'Alimentação', group: 'custos_fixos', amount: 320.to_d, day: 8 },
    { title: 'iFood', category: 'Alimentação', group: 'prazeres', amount: 160.to_d, day: 9 },
    { title: 'Uber', category: 'Transporte', group: 'conforto', amount: 110.to_d, day: 11 },
    { title: 'Cinema e shows', category: 'Lazer', group: 'prazeres', amount: 120.to_d, day: 14 },
    { title: 'Compras online', category: 'Compras', group: 'conforto', amount: 240.to_d, day: 16 },
    { title: 'Hotel no fim de semana', category: 'Lazer', group: 'prazeres', amount: 380.to_d, day: 21,
      months: [0, 2, 4] }
  ].freeze

  # Transferências mensais saindo da conta corrente.
  MONTHLY_TRANSFERENCES = [
    { target: :broker, amount: 2_000.to_d },
    { target: :emergency, amount: 500.to_d }
  ].freeze

  # `contributions` mapeia índice do mês => aporte realizado.
  # `positions` é o valor de mercado consolidado ao final de cada mês.
  FIXED_ASSETS = [
    {
      name: 'Tesouro Selic 2029',
      kind: 'fixed',
      bucket: 'emergency',
      contributions: { 0 => 1_000.to_d },
      positions: [1_000.00, 1_005.20, 1_010.60, 1_016.10, 1_021.90, 1_027.80]
    },
    {
      name: 'CDB Liquidez Diária',
      kind: 'fixed',
      bucket: 'cash',
      contributions: { 0 => 800.to_d, 3 => 1_000.to_d },
      positions: [800.00, 803.60, 807.20, 1_812.00, 1_817.10, 1_822.40]
    }
  ].freeze

  # Ativos variáveis: compras mensais, cotação de fechamento do mês, proventos e
  # (opcionalmente) uma venda para gerar `Transaction::Redeem`.
  VARIABLE_ASSETS = [
    {
      name: 'PETR4',
      kind: 'stock',
      bucket: 'freedom',
      monthly_shares: 15,
      prices: [38.50, 39.20, 37.80, 40.10, 41.50, 42.30],
      dividends: { amount: 1.20, months: [2, 5] }
    },
    {
      name: 'HGLG11',
      kind: 'fii',
      bucket: 'freedom',
      monthly_shares: 25,
      prices: [10.60, 10.75, 10.90, 11.05, 11.20, 11.35],
      dividends: { amount: 0.70, months: [0, 1, 2, 3, 4, 5] },
      sell: { month: 3, shares: 10 }
    },
    {
      name: 'IVVB11',
      kind: 'stock_international',
      bucket: 'freedom',
      monthly_shares: 2,
      prices: [320.00, 328.50, 335.20, 340.90, 348.70, 355.40]
    }
  ].freeze

  INTEREST_ON_EQUITY = { month: 5, amount: 45.60.to_d }.freeze

  ASSET_CLASS_TARGETS = {
    'fixed' => 45,
    'stock' => 25,
    'fii' => 20,
    'stock_international' => 10
  }.freeze

  FINANCING = {
    name: 'Financiamento do carro',
    borrowed_value: 42_000.to_d,
    installments: 48
  }.freeze

  def run
    abort('DemoSeed só pode rodar em ambiente de desenvolvimento.') if Rails.env.production?

    ActiveRecord::Base.transaction do
      purge!
      seed_demo_user!
      seed_isolated_user!
    end

    print_summary
  end

  private

  def purge!
    # A ordem importa: removemos primeiro as tabelas folha para não esbarrar nas
    # foreign keys (transactions -> categories/accounts, proventos -> investimentos).
    Transference.delete_all
    Transaction.delete_all
    Investments::Dividend.delete_all
    Investments::InterestOnEquity.delete_all
    Investments::MonthlyInvestmentsReport.delete_all
    Investments::Negotiation.delete_all
    Investments::Position.delete_all
    Financings::Payment.delete_all
    User.destroy_all

    leftovers = {
      users: User.count,
      accounts: Account::Account.count,
      transactions: Transaction.count,
      investments: Investments::Investment.count,
      financings: Financings::Financing.count,
      user_reports: UserReport.count
    }.select { |_table, count| count.positive? }

    raise "Não foi possível limpar a base: #{leftovers}" if leftovers.any?

    puts 'Base de desenvolvimento limpa.'
  end

  def seed_demo_user!
    @user = User.create!(DEMO_USER.merge(password: PASSWORD))
    @categories = CATEGORY_NAMES.index_with do |name|
      @user.categories.create!(name: name, kind: CATEGORY_KINDS[name])
    end
    configure_categories_env!

    @accounts = create_accounts(@user)
    @investments = { fixed: create_fixed_investments, variable: create_variable_investments }
    @card_invoices = {}

    seed_history
    seed_financing(@user)
    seed_targets(@user)
    seed_past_user_reports
  end

  # Alguns services de receita/resgate dependem desta variável para categorizar,
  # então apontamos para as categorias do usuário demo durante o seed.
  # Proventos (dividendos/JCP) são resolvidos pela categoria de `kind` 'earning'
  # do usuário (no seed, 'Rendimentos').
  def configure_categories_env!
    ENV['INCOMES_CATEGORIES_IDS'] = [
      category_id('Rendimentos'), category_id('Salário'), category_id('Freelance')
    ].join(',')
  end

  def create_accounts(user)
    {
      checking: create_account(user, 'Conta Corrente', 'Account::Savings', STARTING_BALANCES[:checking]),
      emergency: create_account(user, 'Reserva de Emergência', 'Account::Savings', STARTING_BALANCES[:emergency]),
      broker: create_account(user, 'Corretora', 'Account::Broker', STARTING_BALANCES[:broker]),
      card: create_account(user, 'Cartão de Crédito', 'Account::Card', STARTING_BALANCES[:card])
    }
  end

  def create_account(user, name, type, balance)
    account = Accounts::Create.call(name: name, type: type, user_id: user.id, balance: balance, kind: 0)
    ensure_saved!(account, "conta #{name}")
  end

  def create_fixed_investments
    FIXED_ASSETS.to_h do |asset|
      investment = Investments::CreateFixed.call(
        name: asset[:name],
        account_id: @accounts[:broker].id,
        invested_amount: 0,
        current_amount: 0,
        shares_total: 0,
        kind: asset[:kind],
        bucket: asset[:bucket]
      )
      [asset[:name], ensure_saved!(investment, "investimento #{asset[:name]}")]
    end
  end

  def create_variable_investments
    VARIABLE_ASSETS.to_h do |asset|
      investment = Investments::CreateVariable.call(
        name: asset[:name],
        account_id: @accounts[:broker].id,
        invested_amount: 0,
        current_amount: 0,
        shares_total: 0,
        kind: asset[:kind],
        bucket: asset[:bucket]
      )
      [asset[:name], ensure_saved!(investment, "investimento #{asset[:name]}")]
    end
  end

  def seed_history
    history_months.each_with_index do |month, index|
      create_incomes(month, index)
      create_expenses(month, index)
      create_card_expenses(month, index)
      create_transferences(month)
      trade_variable_assets(month, index)
      contribute_fixed_assets(month, index)
      create_quote_marks(month, index)
      create_proventos(month, index)
      pay_previous_invoice(month, index)
    end
  end

  def history_months
    @history_months ||= (0...HISTORY_MONTHS).map do |offset|
      Date.current.beginning_of_month - (HISTORY_MONTHS - 1 - offset).months
    end
  end

  # Nunca gera lançamentos futuros: datas do mês corrente são limitadas a hoje.
  def day_in(month, day)
    [month + (day - 1), Date.current].min
  end

  def formatted_day(month, day)
    day_in(month, day).strftime('%Y-%m-%d')
  end

  def category_id(name)
    @categories.fetch(name).id
  end

  def create_incomes(month, index)
    MONTHLY_INCOMES.each do |income|
      next if income[:months] && !income[:months].include?(index)

      transaction = Transactions::RequestBuilder.call(
        title: income[:title],
        account_id: @accounts[:checking].id,
        type: 'Transaction::Income',
        amount: income[:amount],
        category_id: category_id(income[:category]),
        date: formatted_day(month, income[:day]),
        parcels: 1,
        group: nil,
        recurrence: income[:recurrence],
        kind: 0
      )
      ensure_saved!(transaction, "receita #{income[:title]}")
    end
  end

  def create_expenses(month, index)
    MONTHLY_EXPENSES.each do |expense|
      next if expense[:months] && !expense[:months].include?(index)

      transaction = Transactions::RequestBuilder.call(
        title: expense[:title],
        account_id: @accounts[:checking].id,
        type: 'Transaction::Expense',
        amount: expense[:amount],
        category_id: category_id(expense[:category]),
        date: formatted_day(month, expense[:day]),
        parcels: 1,
        group: expense[:group],
        recurrence: expense[:recurrence],
        kind: 1
      )
      ensure_saved!(transaction, "despesa #{expense[:title]}")
    end
  end

  def create_card_expenses(month, index)
    total = BigDecimal('0')

    CARD_EXPENSES.each do |expense|
      next if expense[:months] && !expense[:months].include?(index)

      transaction = Transactions::RequestBuilder.call(
        title: expense[:title],
        account_id: @accounts[:card].id,
        type: 'Transaction::Expense',
        amount: expense[:amount],
        category_id: category_id(expense[:category]),
        date: formatted_day(month, expense[:day]),
        parcels: 1,
        group: expense[:group],
        recurrence: 'one_time',
        kind: 1
      )
      ensure_saved!(transaction, "despesa de cartão #{expense[:title]}")
      total += expense[:amount]
    end

    @card_invoices[index] = total
  end

  def create_transferences(month)
    MONTHLY_TRANSFERENCES.each do |transference_params|
      transference = Transferences::ProcessRequest.call(
        sender_id: @accounts[:checking].id,
        receiver_id: @accounts[transference_params[:target]].id,
        user_id: @user.id,
        amount: transference_params[:amount],
        date: formatted_day(month, 10)
      )
      ensure_saved!(transference, "transferência para #{@accounts[transference_params[:target]].name}")
    end
  end

  # A fatura do mês anterior é paga no mês corrente; a fatura do mês corrente
  # permanece em aberto (saldo devedor no cartão).
  def pay_previous_invoice(month, index)
    invoice = @card_invoices[index - 1]
    return if invoice.nil? || invoice.zero?

    payment = Invoices::ProcessPayment.call(
      sender_id: @accounts[:checking].id,
      receiver_id: @accounts[:card].id,
      amount: invoice,
      date: formatted_day(month, 25)
    )
    ensure_saved!(payment, "pagamento da fatura do mês #{index}")
  end

  def trade_variable_assets(month, index)
    date = formatted_day(month, 18)

    VARIABLE_ASSETS.each do |asset|
      negotiation = Negotiations::ProcessNegotiationRequest.call(
        investment_id: investment_for(asset).id,
        kind: 'buy',
        amount: asset[:prices].fetch(index),
        shares: asset[:monthly_shares],
        date: date,
        category_id: category_id('Investimentos'),
        group: 'freedom'
      )
      ensure_saved!(negotiation, "compra de #{asset[:name]}")
    end

    sell_variable_asset(date, index)
  end

  def sell_variable_asset(date, index)
    asset = VARIABLE_ASSETS.find { |candidate| candidate[:sell] && candidate[:sell][:month] == index }
    return unless asset

    negotiation = Negotiations::ProcessNegotiationRequest.call(
      investment_id: investment_for(asset).id,
      kind: 'sell',
      amount: asset[:prices].fetch(index),
      shares: asset[:sell][:shares],
      date: date
    )
    ensure_saved!(negotiation, "venda de #{asset[:name]}")
  end

  def contribute_fixed_assets(month, index)
    FIXED_ASSETS.each do |asset|
      amount = asset[:contributions][index]
      next if amount.nil?

      negotiation = Negotiations::ProcessNegotiationRequest.call(
        investment_id: @investments[:fixed].fetch(asset[:name]).id,
        kind: 'buy',
        amount: amount,
        shares: 1,
        date: formatted_day(month, 12),
        category_id: category_id('Investimentos'),
        group: 'metas'
      )
      ensure_saved!(negotiation, "aporte em #{asset[:name]}")
    end
  end

  # Marcação a mercado do mês: define a cotação de fechamento dos ativos
  # variáveis e o valor consolidado dos ativos de renda fixa.
  def create_quote_marks(month, index)
    date = formatted_day(month, 28)

    VARIABLE_ASSETS.each do |asset|
      investment = investment_for(asset).reload

      position = Positions::Create.call(
        investment_id: investment.id,
        amount: asset[:prices].fetch(index),
        shares: investment.shares_total,
        date: date
      )
      ensure_saved!(position, "posição de #{asset[:name]}")
    end

    FIXED_ASSETS.each do |asset|
      investment = @investments[:fixed].fetch(asset[:name]).reload

      position = Positions::Create.call(
        investment_id: investment.id,
        amount: asset[:positions].fetch(index),
        shares: investment.shares_total,
        date: date
      )
      ensure_saved!(position, "posição de #{asset[:name]}")
    end
  end

  def create_proventos(month, index)
    date = formatted_day(month, 21)

    VARIABLE_ASSETS.each do |asset|
      config = asset[:dividends]
      next unless config && config[:months].include?(index)

      investment = investment_for(asset).reload
      next if investment.shares_total.to_i.zero?

      dividend = Dividends::Create.call(
        investment_id: investment.id,
        amount: config[:amount],
        shares: investment.shares_total,
        date: date
      )
      ensure_saved!(dividend, "provento de #{asset[:name]}")
    end

    create_interest_on_equity(month, index)
  end

  def create_interest_on_equity(month, index)
    return unless INTEREST_ON_EQUITY[:month] == index

    interest = InterestOnEquities::Create.call(
      investment_id: investment_for(VARIABLE_ASSETS.first).id,
      amount: INTEREST_ON_EQUITY[:amount],
      date: formatted_day(month, 26)
    )
    ensure_saved!(interest, 'juros sobre capital próprio')
  end

  def investment_for(asset)
    @investments[:variable].fetch(asset[:name])
  end

  def seed_financing(user)
    financing = Financings::Create.call(
      name: FINANCING[:name],
      user_id: user.id,
      borrowed_value: FINANCING[:borrowed_value],
      installments: FINANCING[:installments]
    )
    ensure_saved!(financing, 'financiamento')

    history_months.each_with_index do |month, index|
      payment = Payments::Create.call(
        financing_id: financing.id,
        ordinary: 'true',
        paid_parcels: 1,
        payment_date: formatted_day(month, 5),
        amortization: 780,
        interest: 365.40 - (index * 6.20),
        insurance: 68,
        fees: 25,
        monetary_correction: 0,
        adjustment: 0
      )
      ensure_saved!(payment, "parcela #{index + 1} do financiamento")
    end
  end

  def seed_targets(user)
    result = Portfolio::CreateTarget.call(
      params: ASSET_CLASS_TARGETS.transform_keys { |kind| "kind_#{kind}" },
      user: user
    )
    raise "Falha ao criar as metas de classe de ativo: #{result.errors}" unless result.success?
  end

  # Relatórios fechados dos meses anteriores. O mês corrente é gerado sob demanda
  # pelo `Reports::ConsolidatedUserReport` (dashboard), como em produção.
  def seed_past_user_reports
    history_months.each_with_index do |month, index|
      next if index == HISTORY_MONTHS - 1

      reports = account_reports_for(month)
      savings = reports.reject { |report| report.account.type == 'Account::Card' }
      card_report = reports.find { |report| report.account.type == 'Account::Card' }

      incomes = sum_of(savings, :month_income)
      expenses = sum_of(savings, :month_expense)
      invoice_payments = sum_of(savings, :invoice_payment)
      investments_value = monthly_investments_value(month)
      savings_value = sum_of(savings, :final_account_balance)

      UserReport.create!(
        user_id: @user.id,
        date: month.end_of_month,
        reference: month.strftime('%m/%y'),
        savings: savings_value,
        investments: investments_value,
        total: savings_value + investments_value,
        incomes: incomes,
        expenses: expenses,
        invested: sum_of(savings, :month_invested),
        balance: incomes - expenses - invoice_payments,
        card_expenses: card_report&.month_expense || 0,
        earnings: sum_of(savings, :month_earnings),
        invoice_payments: invoice_payments,
        redeemed: redeemed_total(month)
      )
    end
  end

  def account_reports_for(month)
    Account::AccountReport.where(account_id: @user.accounts.select(:id))
                          .where(reference: month.strftime('%m%y'))
                          .includes(:account)
  end

  def monthly_investments_value(month)
    @user.monthly_investments_reports
         .where(reference_date: month.beginning_of_month)
         .sum(:ending_market_value)
  end

  def redeemed_total(month)
    Transaction::Redeem.where(account_id: @user.accounts.select(:id))
                       .where(date: month.all_month)
                       .sum(:amount)
  end

  def sum_of(reports, attribute)
    reports.sum { |report| report.public_send(attribute).to_d }
  end

  # Segundo usuário apenas com uma conta e uma categoria: serve para validar que
  # os endpoints não vazam dados entre usuários (respostas 404).
  def seed_isolated_user!
    user = User.create!(ISOLATED_USER.merge(password: PASSWORD))
    category = user.categories.create!(name: 'Diversos')
    account = create_account(user, 'Conta Isolada', 'Account::Savings', 1_500.to_d)

    transaction = Transactions::RequestBuilder.call(
      title: 'Receita isolada',
      account_id: account.id,
      type: 'Transaction::Income',
      amount: 1_500,
      category_id: category.id,
      date: Date.current.beginning_of_month.strftime('%Y-%m-%d'),
      parcels: 1,
      group: nil,
      recurrence: 'one_time',
      kind: 0
    )
    ensure_saved!(transaction, 'receita do usuário isolado')
  end

  def ensure_saved!(record, description)
    return record if record&.persisted?

    details = record.respond_to?(:errors) ? record.errors.full_messages.to_sentence.presence : nil
    raise "Falha ao criar #{description}: #{details || 'registro não persistido'}"
  end

  def print_summary
    demo = User.find_by(email: DEMO_USER[:email])
    investment_ids = demo.investments.select(:id)
    financing_ids = demo.financings.select(:id)

    puts ''
    puts '=' * 64
    puts 'Seed de desenvolvimento concluído'
    puts '=' * 64
    puts "Login: #{DEMO_USER[:email]}"
    puts "Senha: #{PASSWORD}"
    puts ''
    puts "Resumo de #{demo.name}:"
    puts "  contas:                  #{demo.accounts.count}"
    puts "  categorias:              #{demo.categories.count}"
    puts "  transações:              #{demo.transactions.count}"
    puts "  transferências:          #{Transference.where(user_id: demo.id).count}"
    puts "  investimentos:           #{investment_ids.count}"
    puts "  negociações:             #{Investments::Negotiation.where(negotiable_id: investment_ids).count}"
    puts "  posições:                #{Investments::Position.where(positionable_id: investment_ids).count}"
    puts "  proventos:               #{Investments::Dividend.where(investment_id: investment_ids).count} " \
         "(+ #{Investments::InterestOnEquity.where(investment_id: investment_ids).count} JCP)"
    puts "  relatórios mensais:      #{demo.monthly_investments_reports.count}"
    puts "  relatórios de conta:     #{Account::AccountReport.where(account_id: demo.accounts.select(:id)).count}"
    puts "  user_reports:            #{demo.user_reports.count}"
    puts "  financiamentos:          #{financing_ids.count} " \
         "(#{Financings::Payment.where(financing_id: financing_ids).count} parcelas)"
    puts "  metas de classe:         #{demo.asset_class_targets.count}"
    puts ''
    puts 'Para os endpoints usarem as mesmas categorias do seed, adicione ao .env:'
    puts "  INCOMES_CATEGORIES_IDS=#{ENV.fetch('INCOMES_CATEGORIES_IDS')}"
    puts ''
  end
end
