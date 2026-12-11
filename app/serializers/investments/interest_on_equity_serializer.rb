module Investments
  class InterestOnEquitySerializer
    include JSONAPI::Serializer

    # O `type` do recurso substitui o antigo `kind` traduzido do decorator.
    set_type :interest_on_equity

    # Date serializa em ISO 8601 ("2026-12-10"); o front formata.
    attributes :date

    # String decimal com 2 casas ("1234.50"), mesmo padrão dos outros serializers.
    attribute :amount do |interest|
      ActiveSupport::NumberHelper.number_to_rounded(interest.amount || 0, precision: 2, delimiter: '')
    end
  end
end
