module Investments
  class InvestmentDetailSerializer < InvestmentSerializer
    set_type :investment

    has_many :negotiations, serializer: NegotiationSerializer do |inv|
      inv.negotiations.order(date: :desc).limit(5)
    end

    has_many :positions, serializer: PositionSerializer do |inv|
      inv.positions.order(date: :desc).limit(5)
    end

    # O decorator juntava dividends + interests_on_equities em `earnings`.
    # Em JSON:API o natural é manter as duas relações separadas.
    has_many :dividends, serializer: DividendSerializer do |inv|
      inv.dividends.order(date: :desc).limit(5)
    end

    has_many :interests_on_equities, serializer: InterestOnEquitySerializer do |inv|
      inv.interests_on_equities.order(date: :desc).limit(5)
    end

    has_many :monthly_reports, serializer: MonthlyInvestmentsReportSerializer do |inv|
      start_date = Date.current.beginning_of_month - 11.months
      end_date   = Date.current.beginning_of_month

      inv.monthly_investments_reports
         .where('reference_date >= ? AND reference_date < ?', start_date, end_date)
         .order(reference_date: :asc)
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
  end
end
