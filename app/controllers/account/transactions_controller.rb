module Account
  class TransactionsController < ApplicationController
    before_action :authenticate_user!
    before_action :set_account
    before_action :set_transaction, only: %i[update anticipate]
    before_action :validate_category, only: %i[create update]

    def index
      transactions = TransactionRepository.for_user_account(
        params[:account_id],
        current_user.id,
        future: ActiveModel::Type::Boolean.new.cast(params[:future])
      )
      serialized_transactions = TransactionSerializer.new(transactions).serializable_hash[:data]
      render json: serialized_transactions, status: :ok
    end

    def create
      transaction = Transactions::RequestBuilder.call(transaction_params)

      if transaction_success?(transaction)
        serialized_transaction = TransactionSerializer.new(transaction).serializable_hash[:data]
        render json: serialized_transaction, status: :created
      else
        render json: { error: error_message_for(transaction) }, status: :unprocessable_entity
      end
    end

    def update
      updated = Transactions::Update.call(@transaction.id, update_params)
      if updated.persisted? && updated.errors.empty?
        serialized_transaction = TransactionSerializer.new(updated).serializable_hash[:data]
        render json: serialized_transaction, status: :ok
      else
        render json: { error: updated.errors.full_messages.to_sentence }, status: :unprocessable_entity
      end
    end

    def anticipate
      anticipate_date = params.dig(:anticipate_transaction, :anticipate_date) || params[:anticipate_date]
      return render json: { error: "Anticipate date can't be blank" }, status: :unprocessable_entity if anticipate_date.blank?

      updated_transaction = Transactions::Anticipate.call(@transaction, anticipate_date)
      if updated_transaction.persisted?
        serialized_transaction = TransactionSerializer.new(updated_transaction).serializable_hash[:data]
        render json: serialized_transaction, status: :ok
      else
        render json: { error: updated_transaction.errors.full_messages.to_sentence }, status: :unprocessable_entity
      end
    end

    private

    def transaction_success?(transaction)
      transaction.persisted? || (transaction.valid? && transaction.errors.empty?)
    end

    def error_message_for(transaction)
      transaction.errors.full_messages.presence || transaction.errors.messages
    end

    def set_account
      @account = ::Account::Account.where(user_id: current_user.id).find_by(id: params[:account_id])
      render json: { error: 'Not Found' }, status: :not_found unless @account
    end

    def set_transaction
      @transaction = @account.transactions.find_by(id: params[:id])
      render json: { error: 'Not Found' }, status: :not_found unless @transaction
    end

    def validate_category
      cat_id = params.dig(:transaction, :category_id)
      return if cat_id.blank?

      category = Category.where(user_id: current_user.id).find_by(id: cat_id)
      return if category

      render json: { error: 'Category not found or does not belong to user' }, status: :unprocessable_entity
    end

    def transaction_params
      params.require(:transaction).permit(:title, :category_id, :amount, :type, :date, :future, :parcels, :group,
                                          :recurrence, :kind)
            .merge(account_id: params[:account_id])
    end

    def update_params
      params.require(:transaction).permit(:title, :category_id, :date, :amount, :group, :recurrence, :kind)
    end
  end
end
