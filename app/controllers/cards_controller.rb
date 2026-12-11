class CardsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_card, only: %i[destroy show]

  def index
    cards = CardRepository.all_by_user(current_user.id)

    serialized_cards = CardSerializer.new(cards).serializable_hash[:data]

    render json: serialized_cards, status: :ok
  end

  def show
    serialized_card = CardSerializer.new(@card).serializable_hash[:data]

    render json: serialized_card, status: :ok
  end

  def create
    @card = ::Card::Create.call(card_params)

    if @card.errors.empty?
      puts "Card created successfully: #{@card.inspect}"
      serialized_card = CardSerializer.new(@card).serializable_hash[:data]

      render json: serialized_card, status: :created
    else
            # puts "Card notcreated successfully: #{@card.errors.inspect}"

            render json: @card.errors, status: :unprocessable_entity
    end
  end

  def update
    @card = ::Card::Update.call(card_params.merge(id: params[:id], user_id: current_user.id))

      if @card.errors.empty?
        serialized_card = CardSerializer.new(@card).serializable_hash[:data]

        render json: serialized_card, status: :ok
      else
        render json: @card.errors, status: :unprocessable_entity
      end
  end

  def destroy
    @card.destroy
    render json: { 'status': ' ok' }, status: :ok
  end

  # def invoice_payment
  #   response = ::Card::ProcessInvoicePayment.call(invoice_payment_params)

  #   if response.valid?
  #     render json: { 'status': 'ok' }, status: :created
  #   else
  #     render json: { 'status': 'error' }, status: :unprocessable_entity
  #   end
  # end

  private

  def set_card
    @card = CardRepository.find(params[:id])
  end

  def card_params
    params.require(:card).permit(:id, :name, :balance, :type).merge(user_id: current_user.id)
  end

  # def invoice_payment_params
  #   params.require(:invoice_payment).permit(:card_id, :account_id, :value, :date, :description)
  # end
end
