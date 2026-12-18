module TransferenceRepository
  module_function

  def all(user_id, limit: 10)
    scope = Transference.where(user_id: user_id)
                        .includes(:sender, :receiver)
                        .order(date: :desc)

    limit ? scope.limit(limit) : scope
  end

  def all_for_user(user_id)
    all(user_id, limit: nil)
  end

  def find_by(params)
    Transference.find_by(params)
  end

  def create!(attributes)
    Transference.create!(attributes)
  end
end
