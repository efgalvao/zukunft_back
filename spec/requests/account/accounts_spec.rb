require 'rails_helper'

RSpec.describe 'Account::AccountsController', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let!(:account) { create(:account, user: user) }
  let!(:other_account) { create(:account, user: other_user) }

  describe 'GET #index' do
    it 'returns a list of accounts for current user', :aggregate_failures do
      sign_in user
      get '/api/v1/accounts'

      expect(response).to be_successful
      parsed_response = JSON.parse(response.body)
      expect(parsed_response.map { |a| a['id'] }).to include(account.id.to_s)
      expect(parsed_response.map { |a| a['id'] }).not_to include(other_account.id.to_s)
    end

    it 'returns 401 when not authenticated' do
      get '/api/v1/accounts'
      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'GET #show' do
    it 'returns account when owned by user', :aggregate_failures do
      sign_in user
      get "/api/v1/accounts/#{account.id}"

      expect(response).to be_successful
      parsed_response = JSON.parse(response.body)
      expect(parsed_response['id']).to eq(account.id.to_s)
    end

    it 'returns 404 when account belongs to another user', :aggregate_failures do
      sign_in user
      get "/api/v1/accounts/#{other_account.id}"

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'POST #create' do
    context 'with valid attributes' do
      it 'creates an account', :aggregate_failures do
        sign_in user
        post '/api/v1/accounts', params: { account: { name: 'New Savings', type: 'Account::Savings' } }

        expect(response).to have_http_status(:created)
        parsed_response = JSON.parse(response.body)
        expect(parsed_response['attributes']['name']).to eq('New Savings')
      end
    end

    context 'with invalid attributes' do
      it 'returns unprocessable entity', :aggregate_failures do
        sign_in user
        post '/api/v1/accounts', params: { account: { name: '', type: 'Account::Savings' } }

        expect(response).to have_http_status(:unprocessable_entity)
      end

      it 'returns unprocessable entity when type is invalid', :aggregate_failures do
        sign_in user
        post '/api/v1/accounts', params: { account: { name: 'Invalid Account', type: 'InvalidType' } }

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)['type']).to include(
          'Tipo de conta inválido. Tipos permitidos: Account::Savings, Account::Broker, Account::Card'
        )
      end
    end
  end

  describe 'PATCH/PUT #update' do
    it 'updates the account', :aggregate_failures do
      sign_in user
      patch "/api/v1/accounts/#{account.id}", params: { account: { name: 'Updated Name', type: account.type } }

      expect(response).to be_successful
      parsed_response = JSON.parse(response.body)
      expect(parsed_response['attributes']['name']).to eq('Updated Name')
    end

    it 'returns 404 for another user account' do
      sign_in user
      patch "/api/v1/accounts/#{other_account.id}", params: { account: { name: 'Hacked', type: other_account.type } }
      expect(response).to have_http_status(:not_found)
    end

    it 'returns unprocessable entity when type is invalid', :aggregate_failures do
      sign_in user
      patch "/api/v1/accounts/#{account.id}", params: { account: { name: 'Invalid Type', type: 'InvalidType' } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)['type']).to include('Tipo de conta inválido')
    end
  end

  describe 'DELETE #destroy' do
    it 'deletes the account', :aggregate_failures do
      sign_in user
      delete "/api/v1/accounts/#{account.id}"

      expect(response).to be_successful
      expect(Account::Account).not_to exist(account.id)
    end
  end

  describe 'POST #consolidate_report' do
    it 'consolidates account report successfully', :aggregate_failures do
      sign_in user
      post "/api/v1/accounts/#{account.id}/consolidate_report", params: { date: Date.current.to_s }

      expect(response).to be_successful
      parsed_response = JSON.parse(response.body)
      expect(parsed_response).to be_present
    end
  end
end
