module Reports
  # Breakdown mensal do `/past_summary`.
  #
  # `category_data`/`charts.categories` consideram apenas despesas
  # (Transaction::Expense), com percentual sobre o total de despesas.
  # `group_data`/`charts.groups` consideram despesas (débito + cartão) e
  # aportes com grupo (Transaction::Investment em Savings/Broker), com
  # percentual sobre `despesas + aportes`; despesas legadas sem grupo entram
  # como `Sem Grupo`. As duas bases podem divergir por design.
  class MonthlyBreakdown
    EXPENSE_TYPE = 'Transaction::Expense'.freeze
    INVESTMENT_TYPE = 'Transaction::Investment'.freeze
    INVESTMENT_ACCOUNT_TYPES = AccountRepository::ACCOUNT_TYPES

    def initialize(user, month, year)
      @user = user
      @month = month.to_i
      @year = year.to_i
      @reference = "#{@month.to_s.rjust(2, '0')}/#{@year.to_s[-2..]}"
      @start_date = Date.new(@year, @month, 1)
      @end_date = @start_date.end_of_month
    end

    def call
      current_report = user_report_data
      previous_report = previous_user_report_data

      {
        summary: current_report,
        expenses_variation: calculate_variation(current_report&.expenses, previous_report&.expenses),
        card_expenses_variation: calculate_variation(current_report&.card_expenses, previous_report&.card_expenses),
        incomes_variation: calculate_variation(current_report&.incomes, previous_report&.incomes),
        invested_variation: calculate_variation(current_report&.investments, previous_report&.investments),
        category_data: format_breakdown(category_breakdown, total_expenses),
        group_data: format_group_breakdown,
        charts: {
          categories: category_breakdown_hash,
          groups: group_breakdown_hash
        }
      }
    end

    private

    def user_account_ids(account_types = nil)
      accounts = @user.accounts
      accounts = accounts.where(type: account_types) if account_types
      accounts.select(:id)
    end

    def expenses_scope
      @expenses_scope ||= Transaction.where(account_id: user_account_ids)
                                     .where(date: @start_date..@end_date)
                                     .where(type: EXPENSE_TYPE)
    end

    def investments_scope
      @investments_scope ||= Transaction
                             .where(account_id: user_account_ids(INVESTMENT_ACCOUNT_TYPES))
                             .where(date: @start_date..@end_date)
                             .where(type: INVESTMENT_TYPE)
                             .where.not(group: nil)
    end

    def total_expenses
      @total_expenses ||= expenses_scope.sum(:amount)
    end

    def total_investments
      @total_investments ||= investments_scope.sum(:amount)
    end

    def group_total
      total_expenses + total_investments
    end

    def user_report_data
      @user.user_reports.find_by(reference: @reference)
    end

    def previous_user_report_data
      prev_month_date = @start_date - 1.month
      prev_ref = "#{prev_month_date.month.to_s.rjust(2, '0')}/#{prev_month_date.year.to_s[-2..]}"
      @user.user_reports.find_by(reference: prev_ref)
    end

    def calculate_variation(current, previous)
      return nil unless current && previous&.positive?

      ((current - previous) / previous.to_f * 100).round(2)
    end

    def format_breakdown(collection, total_sum)
      return [] if total_sum.zero?

      collection.map do |item|
        label = item.try(:name) || (item.group.present? ? item.group.titleize : 'Sem Grupo')

        {
          name: label,
          total: item.total.to_f,
          percentage: ((item.total.to_f / total_sum) * 100).round(2)
        }
      end
    end

    def format_group_breakdown
      return [] if group_total.zero?

      group_breakdown_hash.map do |name, total|
        {
          name: name,
          total: total,
          percentage: ((total / group_total.to_f) * 100).round(2)
        }
      end
    end

    def category_breakdown
      expenses_scope
        .joins(:category)
        .group('categories.name')
        .select('categories.name as name, SUM(transactions.amount) as total')
        .order('total DESC')
    end

    def category_breakdown_hash
      category_breakdown.to_h { |c| [c.name, c.total.to_f] }
    end

    def expense_group_totals
      @expense_group_totals ||= expenses_scope.group(:group).sum(:amount)
    end

    def investment_group_totals
      @investment_group_totals ||= investments_scope.group(:group).sum(:amount)
    end

    def group_breakdown_hash
      @group_breakdown_hash ||= begin
        totals = Hash.new(0.0)
        expense_group_totals.each { |group, total| totals[group_label(group)] += total.to_f }
        investment_group_totals.each { |group, total| totals[group_label(group)] += total.to_f }
        totals.sort_by { |name, total| [-total, name] }.to_h
      end
    end

    def group_label(group)
      group.present? ? group.titleize : 'Sem Grupo'
    end
  end
end
