module Home
  # Dados iniciais do usuário logado: perfil básico e período corrente usado
  # como default pelos endpoints de resumo.
  class UserSerializer < BaseSerializer
    class << self
      def call(user, reference_date = Date.current)
        {
          user: serialize_user(user),
          current_period: serialize_period(reference_date)
        }
      end

      private

      def serialize_user(user)
        {
          id: user.id,
          name: user.name,
          username: user.username,
          email: user.email
        }
      end

      def serialize_period(reference_date)
        {
          month: reference_date.month,
          year: reference_date.year,
          label: reference_date.strftime('%m/%y')
        }
      end
    end
  end
end
