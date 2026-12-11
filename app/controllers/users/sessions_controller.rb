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
      # O Devise encerra a sessão/Warden antes deste callback, então `current_user`
      # já chega nil. Identificamos o usuário pelo token do header (o middleware do
      # devise-jwt já validou e revogou esse token nesta requisição).
      user = user_from_token

      if user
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

    def user_from_token
      token = request.headers['Authorization'].to_s.split(' ').last
      return if token.blank?

      payload = JWT.decode(token, ENV.fetch('JWT_SECRET_KEY'), true, { algorithm: 'HS256' }).first
      User.find_by(id: payload['sub'])
    rescue JWT::DecodeError, KeyError
      nil
    end
  end
end
