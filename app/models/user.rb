class User < ApplicationRecord
  include Devise::JWT::RevocationStrategies::JTIMatcher

  devise :database_authenticatable, :registerable, :validatable, :jwt_authenticatable,
         jwt_revocation_strategy: self

  validates :name, :username, presence: true
  validates :email, presence: true, uniqueness: true

  has_many :categories, dependent: :destroy
  has_many :accounts, class_name: 'Account::Account', dependent: :destroy
  has_many :financings, class_name: 'Financings::Financing', dependent: :destroy
  has_many :user_reports, dependent: :destroy

  has_many :investments, through: :accounts
  has_many :monthly_investments_reports, through: :investments

  has_many :transactions, through: :accounts

  has_many :asset_class_targets, dependent: :destroy
  has_many :targets, class_name: 'AssetClassTarget', dependent: :destroy
end
