class InvoicesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_card
  before_action :set_sender
  before_action :set_amount

  def create
    return if performed?

    result = ::Invoices::ProcessPayment.call(payment_params)

    if paid?(result)
      render json: ::Account::TransactionSerializer.new(result).serializable_hash[:data], status: :created
    else
      render json: { error: failure_message(result) }, status: :unprocessable_entity
    end
  end

  private

  def set_card
    @card = ::Account::Card.where(user_id: current_user.id).find_by(id: params[:card_id])
    render json: { error: 'Not Found' }, status: :not_found unless @card
  end

  def set_sender
    return if performed?
    return render_missing_sender if invoice_params[:sender_id].blank?

    @sender = ::AccountRepository.find_by(id: invoice_params[:sender_id], user_id: current_user.id)
    render json: { error: 'Not Found' }, status: :not_found unless @sender
  end

  def render_missing_sender
    render json: { error: "Sender can't be blank" }, status: :unprocessable_entity
  end

  def set_amount
    return if performed?
    return if amount&.positive?

    render json: { error: 'Amount must be greater than 0' }, status: :unprocessable_entity
  end

  def paid?(result)
    result.is_a?(::Transaction) && result.persisted?
  end

  def failure_message(result)
    messages = result.respond_to?(:errors) ? result.errors.full_messages : []
    messages.to_sentence.presence || 'Unable to process invoice payment'
  end

  def amount
    return @amount if defined?(@amount)

    @amount = BigDecimal(invoice_params[:amount].to_s)
  rescue ArgumentError, TypeError
    @amount = nil
  end

  def payment_params
    {
      sender_id: @sender.id,
      # receiver_id sempre vem da rota (:card_id); o valor enviado no payload é ignorado.
      receiver_id: @card.id,
      amount: amount,
      date: invoice_params[:date]
    }
  end

  def invoice_params
    params.require(:invoice).permit(:sender_id, :receiver_id, :amount, :date)
  end
end
