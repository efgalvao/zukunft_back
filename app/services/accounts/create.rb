module Accounts
  class Create
    VALID_ACCOUNT_TYPES = ['Account::Savings', 'Account::Broker', 'Account::Card'].freeze

    def initialize(account_params)
      @account_params = account_params
    end

    def self.create(account_params)
      new(account_params).create
    end

    def self.call(account_params)
      create(account_params)
    end

    def create
      return error_account(:type, invalid_type_message) if invalid_type?

      @account = Account::Account.new(account_params)
      return @account unless valid_params?

      ActiveRecord::Base.transaction do
        @account.save!
        create_initial_report
        @account
      end
    rescue ActiveRecord::RecordInvalid => e
      @account = e.record
      @account
    rescue StandardError => e
      Rails.logger.error("Error creating account: #{e.message}")
      Rails.logger.error(e.backtrace.join("\n"))
      error_account(:base, e.message)
    end

    private

    attr_reader :account_params, :account

    def invalid_type?
      account_params[:type].present? && !account_params[:type].in?(VALID_ACCOUNT_TYPES)
    end

    def invalid_type_message
      "Tipo de conta inválido. Tipos permitidos: #{VALID_ACCOUNT_TYPES.join(', ')}"
    end

    def error_account(attribute, message)
      @account ||= Account::Account.new
      @account.errors.add(attribute, message)
      @account
    end

    def valid_params?
      if account_params[:name].blank?
        @account.errors.add(:name, "can't be blank")
        return false
      end
      if account_params[:user_id].blank?
        @account.errors.add(:user_id, "can't be blank")
        return false
      end

      true
    end

    def create_initial_report
      Reports::CreateAccountReport.create_report(@account.id)
    end
  end
end
