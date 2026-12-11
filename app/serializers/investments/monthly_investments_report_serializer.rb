module Investments
  class MonthlyInvestmentsReportSerializer
    include JSONAPI::Serializer

    set_type :monthly_investments_report

    MONEY_ATTRIBUTES = %i[
      starting_market_value ending_market_value inflow_amount outflow_amount
      dividends_received accumulated_inflow_amount average_purchase_price
      monthly_appreciation_value
    ].freeze

    PERCENTAGE_ATTRIBUTES = %i[
      monthly_return_percentage accumulated_return_percentage
      portfolio_weight_percentage
    ].freeze

    # Date serializa em ISO 8601 ("2026-12-01"); o front formata como mm/aaaa.
    # Substitui o antigo `formated_reference_date`.
    attributes :reference_date

    # Strings decimais com 2 casas ("1234.50"), mesmo padrão dos outros serializers.
    MONEY_ATTRIBUTES.each do |attr|
      attribute(attr) { |report| money(report.public_send(attr)) }
    end

    # Percentuais como string decimal sem o símbolo ("1.25"); o front adiciona o "%".
    PERCENTAGE_ATTRIBUTES.each do |attr|
      attribute(attr) { |report| percentage(report.public_send(attr)) }
    end

    attribute :starting_shares do |report|
      report.starting_shares.to_i
    end

    attribute :shares_bought do |report|
      report.shares_bought.to_i
    end

    attribute :shares_sold do |report|
      report.shares_sold.to_i
    end

    attribute :ending_shares do |report|
      report.starting_shares.to_i + report.shares_bought.to_i - report.shares_sold.to_i
    end

    class << self
      def money(value)
        ActiveSupport::NumberHelper.number_to_rounded(value || 0, precision: 2, delimiter: '')
      end

      def percentage(value)
        ActiveSupport::NumberHelper.number_to_rounded(value || 0, precision: 2, delimiter: '')
      end
    end
  end
end
