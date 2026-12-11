module Investments
  class InvestmentsController < ApplicationController
    before_action :authenticate_user!
    before_action :set_investment, only: %i[show update update_quote liquidate]

    def index
      investments = InvestmentRepository.all(current_user.id)

      render json: Investments::InvestmentSerializer.new(investments).serializable_hash[:data], status: :ok
    end

    def show
      render json: serialize(@investment, detailed: true), status: :ok
    end

    def create
      return unless account_owned?

      investment = Investments::ProcessInvestmentRequest.call(investment_params)

      if investment.persisted?
        render json: serialize(investment), status: :created
      else
        render json: investment.errors, status: :unprocessable_entity
      end
    rescue ArgumentError => e
      render json: { error: e.message }, status: :unprocessable_entity
    end

    def update
      return unless account_owned?

      investment = Investments::Update.call(update_params)

      if investment.nil?
        render json: { error: 'Not Found' }, status: :not_found
      elsif investment.errors.empty?
        render json: serialize(investment), status: :ok
      else
        render json: investment.errors, status: :unprocessable_entity
      end
    rescue ArgumentError => e
      render json: { error: e.message }, status: :unprocessable_entity
    end

    def update_quote
      investment = Quotes::Update.call(@investment.id)

      render json: serialize(investment, detailed: true), status: :ok
    rescue BrApi::FetchStockQuote::InvalidTickerError => e
      render json: { error: e.message }, status: :unprocessable_entity
    end

    def liquidate
      investment = Investments::Liquidate.call(@investment.id)

      render json: serialize(investment), status: :ok
    end

    private

    def set_investment
      @investment = InvestmentRepository.find_for_user(params[:id], current_user.id)
      return if @investment

      render json: { error: 'Not Found' }, status: :not_found
    end

    def investment_params
      params.require(:investment).permit(:name, :account_id, :invested_amount,
                                         :current_amount, :type, :shares_total, :kind, :bucket)
    end

    # `type` (STI) não é alterável: a troca de classe mudaria as regras de cálculo.
    def update_params
      params.require(:investment)
            .permit(:name, :account_id, :invested_amount, :current_amount, :shares_total, :kind, :bucket)
            .to_h
            .symbolize_keys
            .merge(id: @investment.id)
    end

    # Garante que a conta informada pertence ao current_user (404 caso contrário).
    def account_owned?
      account_id = params.dig(:investment, :account_id)
      return true if account_id.blank?
      return true if current_user.accounts.exists?(id: account_id)

      render json: { error: 'Not Found' }, status: :not_found
      false
    end

    def serialize(investment, detailed: false)
      serializer = detailed ? Investments::InvestmentDetailSerializer : Investments::InvestmentSerializer

      serializer.new(investment).serializable_hash[:data]
    end
  end
end
