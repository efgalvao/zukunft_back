module Home
  # Formatação compartilhada pelos payloads de Home / Relatórios.
  # Valores monetários seguem o padrão das outras fatias: string decimal com
  # duas casas ("1234.50"); datas seguem o padrão ISO (YYYY-MM-DD).
  class BaseSerializer
    MONEY_FIELDS = %i[
      savings investments total incomes expenses invested balance card_expenses
      earnings invoice_payments redeemed
    ].freeze

    class << self
      def money(value)
        ActiveSupport::NumberHelper.number_to_rounded(value || 0, precision: 2, delimiter: '')
      end

      def date(value)
        value&.to_date&.iso8601
      end

      def user_report(report)
        return nil unless report

        {
          id: report.id,
          reference: report.reference,
          date: date(report.date)
        }.merge(report_money_attributes(report))
      end

      # Converte recursivamente apenas valores numéricos: chaves de texto,
      # booleanos e nulos são preservados como estão.
      def money_hash(data)
        case data
        when Hash then data.transform_values { |value| money_hash(value) }
        when Array then data.map { |value| money_hash(value) }
        when Numeric then money(data)
        else data
        end
      end

      private

      def report_money_attributes(report)
        MONEY_FIELDS.index_with do |field|
          money(report.respond_to?(field) ? report.public_send(field) : nil)
        end
      end
    end
  end
end
