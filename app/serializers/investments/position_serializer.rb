module Investments
  class PositionSerializer
    include JSONAPI::Serializer

    set_type :position

    # Date serializa em ISO 8601 ("2026-12-10"); o front formata.
    attributes :date, :shares

    # String decimal com 2 casas ("1234.50"), mesmo padrão do InvestmentSerializer.
    attribute :amount do |position|
      ActiveSupport::NumberHelper.number_to_rounded(position.amount || 0, precision: 2, delimiter: '')
    end
  end
end
