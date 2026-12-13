module Account
  class AccountReportsController < ApplicationController
    before_action :authenticate_user!
    before_action :set_account

    def account_reports
      @account_reports = ::Reports::FetchAccountReports.account_reports(
        account_id: @account.id,
        start_date: params[:start_date],
        end_date: params[:end_date]
      )

      serialized_account_reports = AccountReportSerializer.new(@account_reports).serializable_hash[:data]

      render json: serialized_account_reports, status: :ok
    end

    def current_account_report
      @account_report = ::Reports::FetchAccountReports.current_account_report(account_id: @account.id)

      render_serialized_report
    end

    def account_report
      @account_report = ::Reports::FetchAccountReports.account_report(
        account_id: @account.id,
        reference_date: params[:start_date] || params[:date]
      )

      render_serialized_report
    end

    private

    # Os relatórios são sempre buscados a partir das contas do usuário logado,
    # evitando que um usuário leia (ou consolide) dados de conta alheia.
    def set_account
      account_id = params[:account_id] || params[:id]

      @account = ::Account::Account.where(user_id: current_user.id).find_by(id: account_id)
      render json: { error: 'Not Found' }, status: :not_found if @account.nil?
    end

    def render_serialized_report
      return render json: { error: 'Not Found' }, status: :not_found if @account_report.nil?

      serialized_account_report = AccountReportSerializer.new(@account_report).serializable_hash[:data]

      render json: serialized_account_report, status: :ok
    end
  end
end
