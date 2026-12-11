class HomeController < ApplicationController
  PERIOD_ERROR = 'Período inválido'.freeze
  MONTH_RANGE = (1..12)
  YEAR_RANGE = (1900..2100)

  before_action :authenticate_user!
  before_action :validate_period, only: %i[past_summary download_month_report]

  def index
    render json: Home::UserSerializer.call(current_user), status: :ok
  end

  def show
    dashboard = Users::DashboardDataService.call(current_user.id)

    render json: Home::DashboardSerializer.call(dashboard), status: :ok
  end

  def past_summary
    breakdown = Reports::MonthlyBreakdown.new(current_user, month_param.to_i, year_param.to_i).call

    render json: Home::PastSummarySerializer.call(breakdown), status: :ok
  end

  def transactions
    transactions = Transactions::Fetch.call(transactions_params, current_user.id)

    render json: Account::TransactionSerializer.new(transactions).serializable_hash[:data], status: :ok
  end

  def download_month_report
    report = Reports::MonthReportPdf.call(current_user, period)

    send_data(
      report[:data],
      filename: report[:filename],
      type: 'application/pdf',
      disposition: 'attachment'
    )
  end

  private

  # `Transactions::Fetch` aceita somente `groups` e `categories`.
  def transactions_params
    params.permit(groups: [], categories: [])
  end

  def period
    @period ||= Date.new(year_param.to_i, month_param.to_i, 1)
  end

  def month_param
    params[:month].presence || Date.current.month
  end

  def year_param
    params[:year].presence || Date.current.year
  end

  def validate_period
    return if valid_number?(month_param, MONTH_RANGE) && valid_number?(year_param, YEAR_RANGE)

    render json: { error: PERIOD_ERROR }, status: :unprocessable_entity
  end

  def valid_number?(value, range)
    value.to_s.match?(/\A\d+\z/) && range.cover?(value.to_i)
  end
end
