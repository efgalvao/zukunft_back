module Investments
  class InterestOnEquitiesController < ApplicationController
    before_action :authenticate_user!
    before_action :set_investment

    def index
      interests = InterestOnEquities::Fetch.call(@investment.id)

      render json: Investments::InterestOnEquitySerializer.new(interests).serializable_hash[:data], status: :ok
    end

    def create
      interest = InterestOnEquities::Create.call(interest_params)

      render json: Investments::InterestOnEquitySerializer.new(interest).serializable_hash[:data], status: :created
    rescue ActiveRecord::RecordInvalid => e
      render json: e.record.errors, status: :unprocessable_entity
    end

    private

    def set_investment
      @investment = InvestmentRepository.find_for_user(params[:investment_id], current_user.id)
      return if @investment

      render json: { error: 'Not Found' }, status: :not_found
    end

    def interest_params
      params.require(:interest_on_equity)
            .permit(:date, :amount)
            .to_h
            .symbolize_keys
            .merge(investment_id: @investment.id)
    end
  end
end
