module Investments
  class NegotiationsController < ApplicationController
    before_action :authenticate_user!
    before_action :set_investment

    def index
      negotiations = Negotiations::Fetch.call(@investment.id)

      render json: Investments::NegotiationSerializer.new(negotiations).serializable_hash[:data], status: :ok
    end

    def create
      negotiation = Negotiations::ProcessNegotiationRequest.call(negotiation_params)

      if negotiation.nil?
        render json: { error: I18n.t('investments.errors.invalid_negotiation_kind') },
               status: :unprocessable_entity
      else
        render json: Investments::NegotiationSerializer.new(negotiation).serializable_hash[:data], status: :created
      end
    rescue ActiveRecord::RecordInvalid => e
      render json: e.record.errors, status: :unprocessable_entity
    end

    private

    def set_investment
      @investment = InvestmentRepository.find_for_user(params[:investment_id], current_user.id)
      return if @investment

      render json: { error: 'Not Found' }, status: :not_found
    end

    def negotiation_params
      params.require(:negotiation)
            .permit(:kind, :date, :amount, :shares, :group)
            .to_h
            .symbolize_keys
            .merge(investment_id: @investment.id)
    end
  end
end
