class FinancingsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_financing, only: %i[show update destroy]

  def index
    financings = FinancingRepository.all(current_user.id)

    render json: Financings::FinancingSerializer.new(financings).serializable_hash[:data], status: :ok
  end

  def show
    serialized_financing = Financings::FinancingSerializer.new(
      @financing,
      params: { include_payments: true }
    ).serializable_hash[:data]

    render json: serialized_financing, status: :ok
  end

  def create
    financing = ::Financings::Create.call(financing_params)

    if financing.persisted?
      render json: serialize(financing), status: :created
    else
      render json: financing.errors, status: :unprocessable_entity
    end
  end

  def update
    financing = ::Financings::Update.call(@financing.id, financing_params)

    if financing&.persisted? && financing.errors.empty?
      render json: serialize(financing), status: :ok
    else
      render json: financing ? financing.errors : { error: 'Not Found' },
             status: financing ? :unprocessable_entity : :not_found
    end
  end

  def destroy
    @financing.destroy
    head :no_content
  end

  private

  def set_financing
    @financing = ::Financings::Financing.find_by(id: params[:id], user_id: current_user.id)
    render json: { error: 'Not Found' }, status: :not_found if @financing.nil?
  end

  def financing_params
    params.require(:financing).permit(:name, :borrowed_value, :installments).merge(user_id: current_user.id)
  end

  def serialize(financing)
    Financings::FinancingSerializer.new(financing).serializable_hash[:data]
  end
end
