module Investments
  class Investment < ApplicationRecord
    # self.abstract_class = true
    has_many :dividends, class_name: 'Investments::Dividend', dependent: :destroy
    has_many :interests_on_equities, class_name: 'Investments::InterestOnEquity', dependent: :destroy
    has_many :monthly_investments_reports, class_name: 'Investments::MonthlyInvestmentsReport', dependent: :destroy

    belongs_to :account, class_name: 'Account::Account', touch: true

    validates :name, presence: true
    validates :name,
              uniqueness: { scope: :account_id }

    delegate :user, :name, to: :account, prefix: 'account'

    scope :not_released, -> { where(released: false) }

    enum kind: {
      stock: 0,
      fii: 1,
      reit: 2,
      fixed: 3,
      fixed_international: 4,
      stock_international: 5,
      crypto: 6,
      other: 7
    }

    enum bucket: {
      emergency: 0,
      freedom: 1,
      cash: 2
    }

    def fixed?
      type == 'Investments::FixedInvestment'
    end

    def current_position
      raise NotImplementedError
    end

    def current_price_per_share
      raise NotImplementedError
    end

    def kind_human
      return nil if kind.blank?

      I18n.t("activerecord.attributes.investments/investment.kinds.#{kind}", default: kind.humanize)
    end

    private

    def calculate_current_position
      raise NotImplementedError
    end
  end
end
