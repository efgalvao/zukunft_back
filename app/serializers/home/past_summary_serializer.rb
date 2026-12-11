module Home
  # Payload do resumo mensal detalhado (`Reports::MonthlyBreakdown`).
  class PastSummarySerializer < BaseSerializer
    class << self
      def call(breakdown)
        {
          summary: user_report(breakdown[:summary]),
          expenses_variation: percentage(breakdown[:expenses_variation]),
          card_expenses_variation: percentage(breakdown[:card_expenses_variation]),
          incomes_variation: percentage(breakdown[:incomes_variation]),
          invested_variation: percentage(breakdown[:invested_variation]),
          category_data: serialize_breakdown(breakdown[:category_data]),
          group_data: serialize_breakdown(breakdown[:group_data]),
          charts: serialize_charts(breakdown[:charts])
        }
      end

      private

      def percentage(value)
        value.nil? ? nil : money(value)
      end

      def serialize_breakdown(collection)
        Array(collection).map do |item|
          {
            name: item[:name],
            total: money(item[:total]),
            percentage: money(item[:percentage])
          }
        end
      end

      def serialize_charts(charts)
        {
          categories: money_hash((charts || {})[:categories] || {}),
          groups: money_hash((charts || {})[:groups] || {})
        }
      end
    end
  end
end
