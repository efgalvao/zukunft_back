module Portfolio
  class TargetsController < ApplicationController
    before_action :authenticate_user!
    before_action :validate_kinds, only: %i[create update]

    def index
      render json: serialize(report), status: :ok
    end

    def create
      result = Portfolio::UpdateTargets.new(current_user, targets_params).call

      if result.success?
        render json: serialize(report), status: :created
      else
        render json: { error: result.errors }, status: :unprocessable_entity
      end
    end

    def update
      result = Portfolio::UpdateTargets.new(current_user, targets_params).call

      if result.success?
        render json: serialize(report), status: :ok
      else
        render json: { error: result.errors }, status: :unprocessable_entity
      end
    end

    private

    def targets_params
      params.require(:targets).permit!.to_h.symbolize_keys
    end

    # Valida as classes antes de chegar ao enum (que levantaria ArgumentError).
    def validate_kinds
      invalid_kinds = targets_params.keys.map(&:to_s) - allowed_kinds
      return if invalid_kinds.empty?

      render json: { error: "Classe de ativo inválida: #{invalid_kinds.join(', ')}" }, status: :unprocessable_entity
    end

    def allowed_kinds
      Investments::Investment.kinds.keys
    end

    def report
      Portfolio::CalculatorService.call(current_user.id).merge(
        user_id: current_user.id,
        targets: persisted_targets
      )
    end

    def persisted_targets
      current_user.asset_class_targets.order(:kind).map do |target|
        { kind: target.kind, target_percentage: target.target_percentage.to_f }
      end
    end

    def serialize(report)
      Portfolio::TargetsSerializer.new(report).serializable_hash[:data]
    end
  end
end
