module Investments
  class DividendsController < ApplicationController
    before_action :authenticate_user!
    before_action :set_investment

    def index
      dividends = Dividends::Fetch.call(@investment.id)

      render json: Investments::DividendSerializer.new(dividends).serializable_hash[:data], status: :ok
    end

    def create
      dividend = Dividends::Create.call(dividend_params)

      render json: Investments::DividendSerializer.new(dividend).serializable_hash[:data], status: :created
    rescue ActiveRecord::RecordInvalid => e
      render json: e.record.errors, status: :unprocessable_entity
    end

    private

    def set_investment
      @investment = InvestmentRepository.find_for_user(params[:investment_id], current_user.id)
      return if @investment

      render json: { error: 'Not Found' }, status: :not_found
    end

    def dividend_params
      params.require(:dividend)
            .permit(:date, :amount, :shares)
            .to_h
            .symbolize_keys
            .merge(investment_id: @investment.id)
    end
  end
end
