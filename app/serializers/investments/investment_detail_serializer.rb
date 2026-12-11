module Investments
  class InvestmentDetailSerializer < InvestmentSerializer
    set_type :investment

    # Relações são serializadas inline (mesmo padrão de Financings::FinancingSerializer)
    # para que o `show` devolva o detalhe completo em uma única resposta.
    attribute :negotiations do |inv|
      next [] unless inv.respond_to?(:negotiations)

      serialize_collection(NegotiationSerializer, inv.negotiations.order(date: :desc).limit(5))
    end

    attribute :positions do |inv|
      next [] unless inv.respond_to?(:positions)

      serialize_collection(PositionSerializer, inv.positions.order(date: :desc).limit(5))
    end

    # O decorator juntava dividends + interests_on_equities em `earnings`.
    # Em JSON:API o natural é manter as duas coleções separadas.
    attribute :dividends do |inv|
      serialize_collection(DividendSerializer, InvestmentRepository.dividends_for(inv, 5))
    end

    attribute :interests_on_equities do |inv|
      serialize_collection(InterestOnEquitySerializer, InvestmentRepository.interests_for(inv, 5))
    end

    attribute :monthly_reports do |inv|
      start_date = Date.current.beginning_of_month - 11.months
      end_date   = Date.current.beginning_of_month

      reports = inv.monthly_investments_reports
                   .where('reference_date >= ? AND reference_date < ?', start_date, end_date)
                   .order(reference_date: :asc)

      serialize_collection(MonthlyInvestmentsReportSerializer, reports)
    end

    # Pode ser um registro não persistido, então não serve como relationship.
    attribute :current_month_report do |inv|
      report = Investments::MonthlyInvestmentsReport.month_report(
        investment_id: inv.id,
        reference_date: Date.current
      ) || Investments::MonthlyInvestmentsReport.new(
        investment: inv,
        reference_date: Date.current.beginning_of_month
      )

      MonthlyInvestmentsReportSerializer.new(report).serializable_hash[:data][:attributes]
    end

    class << self
      def serialize_collection(serializer, records)
        serializer.new(records).serializable_hash[:data]
      end
    end
  end
end
