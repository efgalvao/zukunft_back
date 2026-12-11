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
      if account_params[:id].blank?
        @account = Account::Account.new(account_params)
        @account.errors.add(:base, 'ID da conta não pode ficar em branco')
        return @account
      end

      @account = Account::Account.find_by(id: account_params[:id], user_id: account_params[:user_id])
      unless @account
        @account = Account::Account.new(account_params)
        @account.errors.add(:base, 'Not Found')
        return @account
      end

      if account_params[:type].present? && !account_params[:type].in?(VALID_ACCOUNT_TYPES)
        @account.errors.add(:type, 'Tipo de conta inválido')
        return @account
      end

      if account_params[:name].blank?
        @account.errors.add(:name, "can't be blank")
        return @account
      end

      ActiveRecord::Base.transaction do
        @account.update!(account_params)
        @account
      end
    rescue ActiveRecord::RecordInvalid => e
      @account = e.record
      @account
    rescue StandardError => e
      @account ||= Account::Account.new(account_params)
      @account.errors.add(:base, e.message)
      @account
    end

    private

    attr_reader :account_params, :account
  end
end
