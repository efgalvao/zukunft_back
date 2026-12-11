module Account
  class TransactionSerializer
    include JSONAPI::Serializer
    attributes :id, :title, :account_id, :category_id, :amount, :type, :date, :group
  end
end
