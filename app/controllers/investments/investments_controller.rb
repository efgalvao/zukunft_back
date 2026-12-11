module Investments
  class InvestmentsController < ApplicationController
    before_action :authenticate_user!
    before_action :set_investment, only: %i[edit show liquidate]

    def index
      investments = InvestmentRepository.all(current_user.id)

      @investments = Investments::InvestmentListSerializer.new(investments).serializable_hash[:data]

      render json: @investments, status: :ok
    end

    def show
      @investment = Investments::InvestmentDecorator.decorate(@investment)
    end

    # def new
    #   @investment = Investments::Investment.new(type: nil, account_id: params[:account_id])
    # end

    # def edit
    #   @investment = Investments::InvestmentDecorator.decorate(@investment)
    # end

    def create
      @investment = Investments::ProcessInvestmentRequest.call(investment_params)
      if @investment.valid?
        respond_to do |format|
          @investment = Investments::InvestmentDecorator.decorate(@investment)
          format.html { redirect_to investment_path(@investment), notice: 'Investimento criado.' }
          format.turbo_stream { flash.now[:notice] = 'Investimento criado.' }
        end
      else
        render :new, status: :unprocessable_entity
      end
    end

    def update
      @investment = Investments::Update.call(investment_params.merge(id: params[:id]))

      @investment = Investments::InvestmentDecorator.decorate(@investment)
      redirect_to investments_path, notice: 'Investimento atualizado.'
    end

    def update_quote
      investment = Quotes::Update.call(params[:id])

      @investment = Investments::InvestmentDecorator.decorate(investment)

      redirect_to investment_path(@investment), notice: 'Investimento atualizada.'
    end

    def liquidate
      Investments::Liquidate.call(params[:id])

      redirect_to investment_path(@investment), notice: I18n.t('investments.notices.liquidated')
    end

    private

    def set_investment
      @investment = InvestmentRepository.find(params[:id])
    end

    def investment_params
      params.require(:investment).permit(:name, :account_id, :invested_amount,
                                         :current_amount, :type, :shares_total, :kind, :bucket)
    end
  end
end
