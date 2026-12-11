require 'rails_helper'

RSpec.describe 'Users::Sessions', type: :request do
  let(:user) { create(:user, password: '123456') }
  let(:credentials) { { user: { username: user.username, password: '123456' } } }
  let(:authorization_header) { response.headers['Authorization'] }

  describe 'POST /login' do
    context 'with valid credentials' do
      it 'returns the user data and a JWT', :aggregate_failures do
        post '/login', params: credentials, as: :json

        expect(response).to have_http_status(:ok)
        expect(authorization_header).to start_with('Bearer ')

        parsed_response = JSON.parse(response.body)
        expect(parsed_response.dig('status', 'code')).to eq(200)
        expect(parsed_response.dig('status', 'message')).to eq('Login realizado com sucesso.')
        expect(parsed_response.dig('user', 'id')).to eq(user.id)
        expect(parsed_response.dig('user', 'email')).to eq(user.email)
      end

      it 'dispatches a token carrying the users.jti (JTIMatcher regression)' do
        post '/login', params: credentials, as: :json

        token = authorization_header.split(' ').last
        payload = JWT.decode(token, ENV.fetch('JWT_SECRET_KEY'), true, { algorithm: 'HS256' }).first

        expect(user.reload.jti).to be_present
        expect(payload['jti']).to eq(user.jti)
        expect(payload['sub']).to eq(user.id.to_s)
      end

      it 'creates a user with a jti already backfilled' do
        expect(user.jti).to be_present
      end
    end

    context 'with a wrong password' do
      it 'returns unauthorized and does not dispatch a token', :aggregate_failures do
        post '/login', params: { user: { username: user.username, password: 'senha_errada' } }, as: :json

        expect(response).to have_http_status(:unauthorized)
        expect(authorization_header).to be_nil
        expect(JSON.parse(response.body)['error']).to eq('Username ou senha inválidos.')
      end
    end

    context 'with an unknown username' do
      it 'returns unauthorized', :aggregate_failures do
        post '/login', params: { user: { username: 'nao_existe', password: '123456' } }, as: :json

        expect(response).to have_http_status(:unauthorized)
        expect(authorization_header).to be_nil
      end
    end
  end

  describe 'DELETE /logout' do
    context 'when authenticated' do
      it 'revokes the token by rotating the jti', :aggregate_failures do
        post '/login', params: credentials, as: :json
        previous_jti = user.reload.jti

        delete '/logout', headers: { 'Authorization' => authorization_header }, as: :json

        expect(response).to have_http_status(:ok)
        expect(JSON.parse(response.body)['message']).to eq('Logout realizado com sucesso.')
        expect(user.reload.jti).not_to eq(previous_jti)
      end
    end

    context 'without a token' do
      it 'returns unauthorized' do
        delete '/logout', as: :json

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
