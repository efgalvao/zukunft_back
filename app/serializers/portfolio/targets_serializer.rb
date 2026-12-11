module Portfolio
  class TargetsSerializer
    include JSONAPI::Serializer

    # As metas são um recurso "singleton" por usuário: o id do recurso é o user_id.
    set_type :portfolio_targets

    set_id { |report| report[:user_id].to_s }

    attribute :user_id do |report|
      report[:user_id]
    end

    # String decimal com 2 casas ("1234.50"), mesmo padrão dos outros serializers.
    attribute :total_patrimony do |report|
      money(report[:total_patrimony])
    end

    # Alocação por classe de ativo com a meta cadastrada e o desvio.
    attribute :classes do |report|
      report[:classes].map { |asset_class| serialize_class(asset_class) }
    end

    # Metas persistidas (apenas as classes que possuem registro).
    attribute :targets do |report|
      report[:targets].map do |target|
        { kind: target[:kind], target_percentage: percentage(target[:target_percentage]) }
      end
    end

    class << self
      def serialize_class(asset_class)
        {
          kind: asset_class[:kind],
          kind_human: asset_class[:kind_human],
          total_value: money(asset_class[:total_value]),
          real_percentage: percentage(asset_class[:real_percentage]),
          target_percentage: percentage(asset_class[:target_percentage]),
          deviation: percentage(asset_class[:deviation])
        }
      end

      def money(value)
        ActiveSupport::NumberHelper.number_to_rounded(value || 0, precision: 2, delimiter: '')
      end

      def percentage(value)
        ActiveSupport::NumberHelper.number_to_rounded(value || 0, precision: 2, delimiter: '')
      end
    end
  end
end
