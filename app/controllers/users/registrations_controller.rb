# frozen_string_literal: true

module Users
  class RegistrationsController < Devise::RegistrationsController
    respond_to :json

    private

    def respond_with(resource, _opts = {})
      if resource.persisted?
        render json: { message: 'Usuário criado com sucesso.', user: user_payload(resource) }, status: :created
      else
        render json: { errors: resource.errors.full_messages }, status: :unprocessable_entity
      end
    end

    def user_payload(resource)
      { id: resource.id, name: resource.name, email: resource.email }
    end
  end
end
