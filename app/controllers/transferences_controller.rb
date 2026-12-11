class TransferencesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_sender, :set_receiver, :validate_distinct_accounts, :set_amount, only: :create

  def index
    transferences = TransferenceRepository.all(current_user.id, limit: nil)

    render json: TransferenceSerializer.new(transferences).serializable_hash[:data], status: :ok
  end

  def create
    return if performed?

    transference = ::Transferences::ProcessRequest.call(transference_params)

    if success?(transference)
      render json: TransferenceSerializer.new(transference).serializable_hash[:data], status: :created
    else
      render json: { error: failure_message(transference) }, status: :unprocessable_entity
    end
  end

  private

  def set_sender
    return render_missing('Sender') if transference_params[:sender_id].blank?

    @sender = ::AccountRepository.find_by(id: transference_params[:sender_id], user_id: current_user.id)
    render json: { error: 'Not Found' }, status: :not_found unless @sender
  end

  def set_receiver
    return if performed?
    return render_missing('Receiver') if transference_params[:receiver_id].blank?

    @receiver = ::AccountRepository.find_by(id: transference_params[:receiver_id], user_id: current_user.id)
    render json: { error: 'Not Found' }, status: :not_found unless @receiver
  end

  def validate_distinct_accounts
    return if performed?
    return unless @sender.id == @receiver.id

    render json: { error: 'Accounts must be different' }, status: :unprocessable_entity
  end

  def set_amount
    return if performed?
    return if amount&.positive?

    render json: { error: 'Amount must be greater than 0' }, status: :unprocessable_entity
  end

  def success?(transference)
    transference.is_a?(::Transference) && transference.persisted? && transference.errors.empty?
  end

  def failure_message(transference)
    messages = transference.respond_to?(:errors) ? transference.errors.full_messages : []
    messages.to_sentence.presence || 'Unable to process transference'
  end

  def render_missing(field)
    render json: { error: "#{field} can't be blank" }, status: :unprocessable_entity
  end

  def amount
    return @amount if defined?(@amount)

    @amount = BigDecimal(transference_params[:amount].to_s)
  rescue ArgumentError, TypeError
    @amount = nil
  end

  def transference_params
    params.require(:transference)
          .permit(:sender_id, :receiver_id, :date, :amount)
          .merge(user_id: current_user.id)
  end
end
