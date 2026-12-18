module Account
  class AccountSerializer
    include JSONAPI::Serializer
    set_type :account

    attributes :name, :user_id

    attribute :account_type, &:type

    attribute :balance do |account|
      ActiveSupport::NumberHelper.number_to_rounded(account.balance || 0, precision: 2, delimiter: '')
    end
  end
end
