module Financings
  class Financing < ApplicationRecord
    belongs_to :user
    has_many :payments, class_name: 'Financings::Payment', dependent: :destroy

    validates :user_id, :name, presence: true
  end
end
