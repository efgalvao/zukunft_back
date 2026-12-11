module Financings
  class Financing < ApplicationRecord
    belongs_to :user
    has_many :payments, class_name: 'Financings::Payment', dependent: :destroy

    validates :user_id, :name, presence: true
    validates :borrowed_value, numericality: { greater_than_or_equal_to: 0 }
    validates :installments, numericality: { only_integer: true, greater_than_or_equal_to: 0 }
  end
end
