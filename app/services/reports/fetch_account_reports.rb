module Reports
  # Leitura dos relatórios mensais de uma conta.
  #
  # Substitui o `Reports::FetchAccountReports` que era referenciado pelo
  # `Account::AccountReportsController` mas nunca existiu. Mantém o mesmo
  # comportamento do organizer_v2: o relatório do mês corrente é criado
  # (zerado) na primeira leitura, para que a tela de detalhes da conta já
  # abra preenchida.
  module FetchAccountReports
    DEFAULT_MONTHS = 12

    module_function

    # Relatórios do período informado, em ordem cronológica (mais antigo primeiro),
    # formato consumido pela tabela e pelo gráfico de "meses anteriores".
    def account_reports(account_id:, start_date: nil, end_date: nil)
      period_start, period_end = period(start_date, end_date)

      AccountReportRepository
        .by_period(account_id, period_start, period_end)
        .order(date: :asc)
    end

    # Relatório do mês corrente. Quando a conta ainda não possui relatório do mês,
    # `Account::Account#current_report` cria um zerado.
    def current_account_report(account_id:)
      account = find_account(account_id)
      return nil if account.nil?

      report = report_for_month(account, Date.current)
      return report if report

      created_report = account.current_report
      return created_report if created_report&.persisted?

      # Corrida com outra requisição (ex.: duplo disparo do efeito no React em
      # desenvolvimento): o registro criado pela outra requisição é reaproveitado.
      report_for_month(account, Date.current)
    end

    # Relatório do mês de referência (default: mês corrente).
    def account_report(account_id:, reference_date: nil)
      account = find_account(account_id)
      return nil if account.nil?

      date = parse_date(reference_date) || Date.current

      report_for_month(account, date) || account.month_report(date)
    end

    def find_account(account_id)
      return nil if account_id.blank?

      Account::Account.find_by(id: account_id)
    end

    def report_for_month(account, date)
      account.account_reports.where(date: date.all_month).order(date: :desc).first
    end

    # Default: últimos `DEFAULT_MONTHS` meses, incluindo o mês corrente.
    def period(start_date, end_date)
      parsed_start = parse_date(start_date)
      parsed_end = parse_date(end_date)

      default_end = Date.current.end_of_month
      default_start = (Date.current - (DEFAULT_MONTHS - 1).months).beginning_of_month

      period_start = parsed_start || default_start
      period_end = parsed_end || default_end

      period_start, period_end = period_end, period_start if period_start > period_end

      [period_start, period_end]
    end

    def parse_date(value)
      return value if value.is_a?(Date)
      return nil if value.blank?

      Date.parse(value.to_s)
    rescue ArgumentError, TypeError
      nil
    end

    private_class_method :find_account, :report_for_month, :period, :parse_date
  end
end
