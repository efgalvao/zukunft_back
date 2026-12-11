module Investments
  class PositionsController < ApplicationController
    before_action :authenticate_user!
    before_action :set_investment

    def index
      positions = Positions::Fetch.call(@investment.id)

      render json: Investments::PositionSerializer.new(positions).serializable_hash[:data], status: :ok
    end

    def create
      position = Positions::Create.call(position_params)

      render json: Investments::PositionSerializer.new(position).serializable_hash[:data], status: :created
    rescue ArgumentError => e
      render json: { error: e.message }, status: :unprocessable_entity
    end

    private

    def set_investment
      @investment = InvestmentRepository.find_for_user(params[:investment_id], current_user.id)
      return if @investment

      render json: { error: 'Not Found' }, status: :not_found
    end

    def position_params
      params.require(:position)
            .permit(:date, :amount, :shares)
            .to_h
            .symbolize_keys
            .merge(investment_id: @investment.id)
    end
  end
end
