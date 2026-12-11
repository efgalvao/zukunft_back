class CardSerializer
  include JSONAPI::Serializer
  set_type :card

  attributes :name, :user_id, :updated_at

  attribute :account_type, &:type

  attribute :balance do |card|
    ActiveSupport::NumberHelper.number_to_rounded(card.balance || 0, precision: 2, delimiter: '')
  end

  attribute :expenses_by_category,
            if: ->(_card, serializer_params) { serializer_params.key?(:expenses_by_category) } do |_card, serializer_params|
    serializer_params[:expenses_by_category]
  end
end
