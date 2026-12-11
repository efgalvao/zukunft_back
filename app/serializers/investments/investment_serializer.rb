# app/serializers/investments/investment_serializer.rb
module Investments
  class InvestmentSerializer
    include JSONAPI::Serializer

    set_type :investment

    # `kind` e `bucket` saem como a chave crua do enum (o front traduz).
    attributes :name, :account_id, :kind, :bucket, :released, :shares_total

    # `type` colide semanticamente com o `type` do JSON:API (nível do recurso),
    # então o STI é exposto como investment_type.
    attribute :investment_type, &:type

    attribute :display_name do |inv|
      if inv.name.length <= 7 || variable?(inv)
        inv.name.upcase
      else
        inv.name.capitalize
      end
    end

    attribute :asset_class do |inv|
      variable?(inv) ? 'variable' : 'fixed'
    end

    # Valores monetários: string decimal com 2 casas ("1234.50"),
    # sem perda de precisão e sem formatação de locale.
    attribute :invested_amount do |inv|
      money(inv.invested_amount)
    end

    attribute :current_amount do |inv|
      money(inv.current_amount)
    end

    # Mantém o comportamento original do decorator (retorna current_amount).
    attribute :current_price_per_share do |inv|
      money(inv.current_amount)
    end

    attribute :balance do |inv|
      amount = variable?(inv) ? inv.current_amount * inv.shares_total : inv.current_amount
      money(amount)
    end

    attribute :average_price do |inv|
      if variable?(inv)
        shares = inv.shares_total.to_i
        money(shares.zero? ? 0 : inv.invested_amount / shares)
      else
        money(inv.invested_amount)
      end
    end

    # `account` não é serializado: o vínculo já é exposto por `account_id`.
    link :self do |inv|
      "/api/v1/investments/#{inv.id}"
    end

    class << self
      def variable?(inv)
        inv.type == 'Investments::VariableInvestment'
      end

      def money(value)
        ActiveSupport::NumberHelper.number_to_rounded(value || 0, precision: 2, delimiter: '')
      end
    end
  end
end
