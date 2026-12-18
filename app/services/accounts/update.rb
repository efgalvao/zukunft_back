module Accounts
  class Update
    VALID_ACCOUNT_TYPES = ['Account::Savings', 'Account::Broker', 'Account::Card'].freeze

    def initialize(account_params)
      @account_params = account_params
    end

    def self.update(account_params)
      new(account_params).update
    end

    def self.call(account_params)
      update(account_params)
    end

    def update
      return error_account(:base, 'ID da conta não pode ficar em branco') if account_params[:id].blank?

      @account = Account::Account.find_by(id: account_params[:id], user_id: account_params[:user_id])
      return error_account(:base, 'Not Found') unless @account
      return error_account(:type, 'Tipo de conta inválido') if invalid_type?
      return error_account(:name, "can't be blank") if account_params[:name].blank?

      ActiveRecord::Base.transaction do
        @account.update!(account_params)
        @account
      end
    rescue ActiveRecord::RecordInvalid => e
      @account = e.record
      @account
    rescue StandardError => e
      Rails.logger.error("Error updating account: #{e.message}")
      error_account(:base, e.message)
    end

    private

    attr_reader :account_params, :account

    def invalid_type?
      account_params[:type].present? && !account_params[:type].in?(VALID_ACCOUNT_TYPES)
    end

    def error_account(attribute, message)
      @account = Account::Account.new unless @account&.persisted?
      @account.errors.add(attribute, message)
      @account
    end
  end
end
