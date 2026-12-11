require 'rails_helper'

RSpec.describe 'Account::TransactionsController', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:account) { create(:account, user: user) }
  let(:other_account) { create(:account, user: other_user) }
  let(:category) { create(:category, user: user) }
  let!(:transaction_item) { create(:transaction, account: account, category: category) }

  describe 'GET #index' do
    it 'returns list of transactions for account', :aggregate_failures do
      sign_in user
      get "/api/v1/accounts/#{account.id}/transactions"

      expect(response).to be_successful
      parsed_response = JSON.parse(response.body)
      expect(parsed_response).not_to eq('[]')
    end

    it 'returns 404 for other user account' do
      sign_in user
      get "/api/v1/accounts/#{other_account.id}/transactions"
      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'POST #create' do
    context 'with valid attributes' do
      it 'creates a transaction', :aggregate_failures do
        sign_in user
        post "/api/v1/accounts/#{account.id}/transactions", params: {
          transaction: {
            title: 'Supermarket',
            amount: '50.00',
            type: 'Transaction::Expense',
            date: Date.current.to_s,
            category_id: category.id,
            group: 'custos_fixos',
            recurrence: 'one_time',
            kind: 'outflow'
          }
        }

        expect(response).to have_http_status(:created)
        parsed_response = JSON.parse(response.body)
        expect(parsed_response['attributes']['title']).to eq('Supermarket')
      end
    end

    context 'with invalid attributes' do
      it 'returns unprocessable entity when title is blank', :aggregate_failures do
        sign_in user
        post "/api/v1/accounts/#{account.id}/transactions", params: {
          transaction: {
            title: '',
            amount: '50.00',
            type: 'Transaction::Expense',
            date: Date.current.to_s
          }
        }

        expect(response).to have_http_status(:unprocessable_entity)
      end
    end
  end

  describe 'PATCH/PUT #update' do
    it 'updates a transaction', :aggregate_failures do
      sign_in user
      patch "/api/v1/accounts/#{account.id}/transactions/#{transaction_item.id}", params: {
        transaction: {
          title: 'Updated Title'
        }
      }

      expect(response).to be_successful
      parsed_response = JSON.parse(response.body)
      expect(parsed_response['attributes']['title']).to eq('Updated Title')
    end
  end

  describe 'POST #anticipate' do
    let!(:installment_transaction) { create(:transaction, account: account, category: category, recurrence: 'installment') }

    it 'anticipates transaction successfully', :aggregate_failures do
      sign_in user
      post "/api/v1/accounts/#{account.id}/transactions/#{installment_transaction.id}/anticipate", params: {
        anticipate_transaction: {
          anticipate_date: (Date.current + 1.month).to_s
        }
      }

      expect(response).to be_successful
      parsed_response = JSON.parse(response.body)
      expect(parsed_response['attributes']['title']).to include('anticipated')
    end
  end
end
