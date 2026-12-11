module Investments
  class DividendSerializer
    include JSONAPI::Serializer

    # O `type` do recurso já distingue dividendo de juros sobre capital próprio,
    # substituindo o antigo `kind` traduzido do decorator.
    set_type :dividend

    # Date serializa em ISO 8601 ("2026-12-10"); o front formata.
    attributes :date, :shares

    # String decimal com 2 casas ("1234.50"), mesmo padrão dos outros serializers.
    attribute :amount do |dividend|
      ActiveSupport::NumberHelper.number_to_rounded(dividend.amount || 0, precision: 2, delimiter: '')
    end
  end
end
