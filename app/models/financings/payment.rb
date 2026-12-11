module Financings
  class Payment < ApplicationRecord
    belongs_to :financing, class_name: 'Financings::Financing'

    scope :ordered, -> { order(payment_date: :desc) }
    scope :ordinary, -> { where(ordinary: true) }

    validates :payment_date, presence: true
    validates :parcel, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
    validates :paid_parcels, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  end
end
