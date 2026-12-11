class PaymentsController < ApplicationController
  PAYMENT_ATTRIBUTES = %i[
    ordinary parcel paid_parcels payment_date amortization interest insurance fees adjustment monetary_correction
  ].freeze

  before_action :authenticate_user!
  before_action :set_financing
  before_action :set_payment, only: %i[update destroy]

  def create
    payment = ::Payments::Create.call(create_params)

    if payment.persisted?
      render json: serialize(payment), status: :created
    else
      render_payment_errors(payment)
    end
  end

  def update
    payment = ::Payments::Update.call(@payment.id, update_params)

    if payment&.persisted? && payment.errors.empty?
      render json: serialize(payment), status: :ok
    else
      render_payment_errors(payment)
    end
  end

  def destroy
    PaymentRepository.destroy(@payment)
    head :no_content
  end

  private

  def set_financing
    @financing = ::Financings::Financing.find_by(id: params[:financing_id], user_id: current_user.id)
    render json: { error: 'Not Found' }, status: :not_found if @financing.nil?
  end

  def set_payment
    @payment = @financing.payments.find_by(id: params[:id])
    render json: { error: 'Not Found' }, status: :not_found if @payment.nil?
  end

  def create_params
    permitted = payment_params
    permitted[:ordinary] = boolean_string(permitted[:ordinary], default: true)
    permitted[:paid_parcels] = 1 if permitted[:paid_parcels].nil?
    permitted.merge(financing_id: @financing.id)
  end

  def update_params
    submitted = payment_params.to_h.symbolize_keys
    merged = PAYMENT_ATTRIBUTES.index_with { |attribute| @payment.public_send(attribute) }.merge(submitted)
    merged[:ordinary] = boolean_string(merged[:ordinary])
    merged
  end

  def payment_params
    params.require(:payment).permit(*PAYMENT_ATTRIBUTES)
  end

  def boolean_string(value, default: false)
    ActiveModel::Type::Boolean.new.cast(value.nil? ? default : value).to_s
  end

  def serialize(payment)
    Financings::PaymentSerializer.new(payment).serializable_hash[:data]
  end

  def render_payment_errors(payment)
    return render json: { error: 'Unable to process payment' }, status: :unprocessable_entity if
      payment.nil? || payment.errors.empty?

    render json: payment.errors, status: :unprocessable_entity
  end
end
