class TransferenceSerializer
  include JSONAPI::Serializer
  set_type :transference

  attributes :sender_id, :receiver_id, :user_id, :date

  attribute :amount do |transference|
    ActiveSupport::NumberHelper.number_to_rounded(transference.amount || 0, precision: 2, delimiter: '')
  end

  attribute :sender_name do |transference|
    transference.sender&.name
  end

  attribute :receiver_name do |transference|
    transference.receiver&.name
  end
end
