module Financings
  class FinancingSerializer
    include JSONAPI::Serializer

    set_type :financing

    attributes :name, :installments, :user_id

    attribute :borrowed_value do |financing|
      ActiveSupport::NumberHelper.number_to_rounded(financing.borrowed_value || 0, precision: 2, delimiter: '')
    end

    attribute :payments,
              if: ->(_financing, serializer_params) { serializer_params.key?(:include_payments) } do |financing|
      Financings::PaymentSerializer.new(financing.payments.ordered).serializable_hash[:data]
    end
  end
end
