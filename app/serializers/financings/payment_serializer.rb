module Financings
  class PaymentSerializer
    include JSONAPI::Serializer

    set_type :payment

    attributes :financing_id, :ordinary, :parcel, :paid_parcels, :payment_date

    attribute(:amortization) { |payment| money(payment.amortization) }
    attribute(:interest) { |payment| money(payment.interest) }
    attribute(:insurance) { |payment| money(payment.insurance) }
    attribute(:fees) { |payment| money(payment.fees) }
    attribute(:adjustment) { |payment| money(payment.adjustment) }
    attribute(:monetary_correction) { |payment| money(payment.monetary_correction) }

    def self.money(value)
      ActiveSupport::NumberHelper.number_to_rounded(value || 0, precision: 2, delimiter: '')
    end
  end
end
