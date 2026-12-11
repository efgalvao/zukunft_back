module Investments
  class NegotiationSerializer
    include JSONAPI::Serializer

    set_type :negotiation

    # `kind` sai como a chave crua do enum (buy/sell/liquidation); o front traduz.
    attributes :kind, :date, :shares, :negotiable_type, :negotiable_id

    # String decimal com 2 casas ("1234.50"), mesmo padrão dos outros serializers.
    attribute :amount do |negotiation|
      ActiveSupport::NumberHelper.number_to_rounded(negotiation.amount || 0, precision: 2, delimiter: '')
    end
  end
end
