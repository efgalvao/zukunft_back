class CardsController < ApplicationController
  CARD_TYPE = 'Account::Card'.freeze

  before_action :authenticate_user!
  before_action :set_card, only: %i[show update destroy]

  def index
    cards = CardRepository.all_by_user(current_user.id)

    render json: CardSerializer.new(cards).serializable_hash[:data], status: :ok
  end

  def show
    serialized_card = CardSerializer.new(
      @card,
      params: { expenses_by_category: expenses_by_category }
    ).serializable_hash[:data]

    render json: serialized_card, status: :ok
  end

  def create
    card = ::Accounts::Create.call(card_params)

    if card.persisted?
      render json: CardSerializer.new(card).serializable_hash[:data], status: :created
    else
      render json: card.errors, status: :unprocessable_entity
    end
  end

  def update
    card = ::Accounts::Update.call(card_params.merge(id: @card.id, user_id: current_user.id))

    if card.errors.empty?
      render json: CardSerializer.new(card).serializable_hash[:data], status: :ok
    else
      render json: card.errors, status: :unprocessable_entity
    end
  end

  def destroy
    @card.destroy
    head :no_content
  end

  private

  def set_card
    @card = ::Account::Card.where(user_id: current_user.id).find_by(id: params[:id])
    render json: { error: 'Not Found' }, status: :not_found unless @card
  end

  def card_params
    params.require(:card).permit(:name).merge(type: CARD_TYPE, user_id: current_user.id)
  end

  def expenses_by_category
    expenses = ::Reports::FetchExpensesByCategory.call(current_user.id, @card.id)[:card_expenses] || {}

    expenses.transform_values do |total|
      ActiveSupport::NumberHelper.number_to_rounded(total, precision: 2, delimiter: '')
    end
  end
end
