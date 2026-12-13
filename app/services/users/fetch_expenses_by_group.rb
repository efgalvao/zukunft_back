module Users
  # Composição do bloco "Por grupo · real × meta" do dashboard.
  #
  # - `debit`: despesas (Transaction::Expense) de contas Savings/Broker;
  # - `card`: despesas (Transaction::Expense) de contas Card;
  # - `invested`: aportes (Transaction::Investment) de contas Savings/Broker.
  #
  # `Total` é a soma das seis linhas (débito + cartão + aportes do mês).
  # Despesas e aportes sem grupo ficam fora da composição para manter o
  # fechamento do detalhe; nesse cenário `summary[:debit]`, `summary[:card]` e
  # `summary[:invested]` podem ser menores que `UserReport#expenses`,
  # `UserReport#card_expenses` e `UserReport#invested`, respectivamente.
  class FetchExpensesByGroup < ApplicationService
    GROUP_LABELS = {
      metas: :Metas,
      conhecimento: :Conhecimento,
      liberdade_financeira: :'Liberdade Financeira',
      custos_fixos: :'Custos Fixos',
      conforto: :Conforto,
      prazeres: :Prazeres
    }.freeze

    INVESTMENT_ACCOUNT_TYPES = AccountRepository::ACCOUNT_TYPES

    def initialize(user_id)
      @user_id = user_id
    end

    def self.call(user_id)
      new(user_id).call
    end

    # Retorna `groups`, `summary` e `detail` em uma única execução de queries.
    def self.composition(user_id)
      new(user_id).composition
    end

    def call
      composition[:groups]
    end

    def composition
      @composition ||= {
        groups: groups,
        summary: summary,
        detail: detail
      }
    end

    private

    attr_reader :user_id

    def groups
      @groups ||= detail.transform_values { |values| values[:total] }
    end

    def summary
      @summary ||= begin
        total = detail.fetch(:Total)
        {
          debit: total[:debit],
          card: total[:card],
          total: (total[:debit] + total[:card]).round(2),
          invested: total[:invested],
          groups_total: groups[:Total]
        }
      end
    end

    def detail
      @detail ||= begin
        data = GROUP_LABELS.each_with_object({}) do |(group, label), result|
          group_key = group.to_s
          debit = debit_expenses[group_key].to_f
          card = card_expenses[group_key].to_f
          invested = investments[group_key].to_f

          result[label] = {
            debit: debit,
            card: card,
            invested: invested,
            total: (debit + card + invested).round(2)
          }
        end

        data[:Total] = total_row(data.values)
        data
      end
    end

    def total_row(rows)
      {
        debit: rows.sum { |row| row[:debit] }.round(2),
        card: rows.sum { |row| row[:card] }.round(2),
        invested: rows.sum { |row| row[:invested] }.round(2),
        total: rows.sum { |row| row[:total] }.round(2)
      }
    end

    def debit_expenses
      @debit_expenses ||= expenses_scope(AccountRepository::ACCOUNT_TYPES).group(:group).sum(:amount)
    end

    def card_expenses
      @card_expenses ||= expenses_scope(AccountRepository::CARD_TYPES).group(:group).sum(:amount)
    end

    def investments
      @investments ||= Transaction::Investment
                       .where(account: accounts_for(INVESTMENT_ACCOUNT_TYPES))
                       .where(date: current_month_range)
                       .where.not(group: nil)
                       .group(:group)
                       .sum(:amount)
    end

    def expenses_scope(account_types)
      Transaction::Expense
        .where(account: accounts_for(account_types))
        .where(date: current_month_range)
        .where.not(group: nil)
    end

    def accounts_for(account_types)
      Account::Account.where(user_id: user_id, type: account_types)
    end

    def current_month_range
      @current_month_range ||= Date.current.beginning_of_month..Date.current.end_of_month
    end
  end
end
