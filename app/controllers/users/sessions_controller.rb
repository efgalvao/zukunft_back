# frozen_string_literal: true

module Users
  class SessionsController < Devise::SessionsController
    include RackSessionsFix

    respond_to :json

    private

    def respond_with(resource, _opts = {})
      render json: {
        status: { code: 200, message: 'Login realizado com sucesso.' },
        user: { id: resource.id, name: resource.name, email: resource.email }
      }, status: :ok
    end

    def respond_to_on_destroy
      # if request.headers['Authorization'].present?
      #   jwt_payload = JWT.decode(request.headers['Authorization'].split(' ').last,
      #                            ENV['JWT_SECRET_KEY']).first
      #   current_user = User.find(jwt_payload['sub'])
      # end

      if current_user
        render json: {
          status: 200,
          message: 'Logout realizado com sucesso.'
        }, status: :ok
      else
        render json: {
          status: 401,
          message: 'Sessão não encontrada.'
        }, status: :unauthorized
      end
    end
  end
end
