module Account
  class AccountsController < ApplicationController
    before_action :authenticate_user!
    before_action :set_account, only: %i[show update destroy consolidate_report]

    def index
      @accounts = AccountRepository.all_by_user(current_user.id)

      serialized_accounts = AccountSerializer.new(@accounts).serializable_hash[:data]
      render json: serialized_accounts, status: :ok
    end

    def show
      serialized_account = AccountSerializer.new(@account).serializable_hash[:data]
      render json: serialized_account, status: :ok
    end

    def create
      @account = ::Accounts::Create.call(account_params)

      if @account.persisted?
        serialized_account = AccountSerializer.new(@account).serializable_hash[:data]
        render json: serialized_account, status: :created
      else
        render json: @account.errors, status: :unprocessable_entity
      end
    end

    def update
      @account = ::Accounts::Update.call(account_params.merge(id: params[:id], user_id: current_user.id))

      if @account.errors.empty?
        serialized_account = AccountSerializer.new(@account).serializable_hash[:data]
        render json: serialized_account, status: :ok
      else
        render json: @account.errors, status: :unprocessable_entity
      end
    end

    def destroy
      @account.destroy
      head :no_content
    end

    def consolidate_report
      report = Reports::ConsolidateAccountReport.call(@account, params[:date] || Date.current)
      if report
        serialized_report = AccountReportSerializer.new(report).serializable_hash[:data]
        render json: serialized_report, status: :ok
      else
        render json: { error: 'Unable to consolidate report' }, status: :unprocessable_entity
      end
    end

    private

    def set_account
      @account = ::Account::Account.where(user_id: current_user.id).find_by(id: params[:id])
      render json: { error: 'Not Found' }, status: :not_found unless @account
    end

    def account_params
      params.require(:account).permit(:id, :name, :balance, :type).merge(user_id: current_user.id)
    end
  end
end
