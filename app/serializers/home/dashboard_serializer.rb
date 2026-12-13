module Home
  # Payload consolidado do dashboard (`Users::DashboardDataService`).
  # Valores monetários são devolvidos como string decimal com duas casas.
  class DashboardSerializer < BaseSerializer
    class << self
      def call(dashboard)
        base_payload(dashboard).merge(
          accounts: serialize_accounts(dashboard.accounts),
          cards: serialize_cards(dashboard.cards),
          investments_by_bucket: serialize_buckets(dashboard.investments_by_bucket || {})
        )
      end

      private

      def base_payload(dashboard)
        {
          user_report: user_report(dashboard.user_report),
          past_reports: serialize_reports(dashboard.past_reports),
          past_reports_chart_data: money_source(dashboard.past_reports_chart_data),
          expense_by_category: money_source(dashboard.expense_by_category),
          incomes_by_category: money_source(dashboard.incomes_by_category),
          expenses_by_group: money_source(dashboard.expenses_by_group),
          expenses_summary: money_source(dashboard.expenses_summary),
          expenses_by_group_detail: money_source(dashboard.expenses_by_group_detail),
          ideal_expenses_data: money_source(dashboard.ideal_expenses_data),
          investments_allocation_percentual: money_source(dashboard.investments_allocation_percentual)
        }
      end

      def serialize_reports(reports)
        Array(reports).map { |report| user_report(report) }
      end

      # Serviços do dashboard podem devolver `nil` quando não há dados.
      def money_source(data)
        money_hash(data || {})
      end

      def serialize_accounts(accounts)
        Array(accounts).map do |account|
          {
            id: account[:id],
            name: account[:name],
            balance: money(account[:balance]),
            investments: money(account[:investments]),
            total: money(account[:total])
          }
        end
      end

      def serialize_cards(cards)
        Array(cards).map do |card|
          {
            id: card[:id],
            name: card[:name],
            month_incomes: money(card[:month_incomes]),
            month_expenses: money(card[:month_expenses]),
            month_balance: money(card[:month_balance]),
            card_balance: money(card[:card_balance])
          }
        end
      end

      def serialize_buckets(buckets)
        buckets.transform_values do |bucket|
          {
            total_invested: money(bucket[:total_invested]),
            total_current: money(bucket[:total_current]),
            count: bucket[:count],
            bucket: bucket[:bucket]
          }
        end
      end
    end
  end
end
