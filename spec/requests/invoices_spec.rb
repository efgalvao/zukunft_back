require 'rails_helper'

RSpec.describe 'Invoices', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:card) { create(:account, :card, user: user, name: 'Credit Card', balance: 0) }
  let(:sender) { create(:account, user: user, name: 'Checking', balance: 500) }

  describe 'POST /api/v1/cards/:card_id/invoice' do
    it 'pays the invoice moving the amount from sender to card', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/cards/#{card.id}/invoice",
             params: { invoice: { sender_id: sender.id, amount: '100.00', date: '2026-12-11' } }
      end.to change(Transaction::InvoicePayment, :count).by(2)

      expect(response).to have_http_status(:created)
      expect(sender.reload.balance).to eq(400)
      expect(card.reload.balance).to eq(100)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response['attributes']['type']).to eq('Transaction::InvoicePayment')
      expect(parsed_response['attributes']['account_id']).to eq(card.id)
      expect(parsed_response['attributes']['date']).to eq('2026-12-11')
    end

    it 'defaults the payment date to today when it is not informed', :aggregate_failures do
      sign_in user
      post "/api/v1/cards/#{card.id}/invoice", params: { invoice: { sender_id: sender.id, amount: '10.00' } }

      expect(response).to have_http_status(:created)
      expect(JSON.parse(response.body)['attributes']['date']).to eq(Date.current.to_s)
    end

    it 'ignores the receiver_id from the payload and pays the card of the route', :aggregate_failures do
      other_card = create(:account, :card, user: user, balance: 0)

      sign_in user
      post "/api/v1/cards/#{card.id}/invoice",
           params: { invoice: { sender_id: sender.id, receiver_id: other_card.id, amount: '50.00' } }

      expect(response).to have_http_status(:created)
      expect(card.reload.balance).to eq(50)
      expect(other_card.reload.balance).to eq(0)
    end

    it 'returns 422 when the amount is blank', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/cards/#{card.id}/invoice", params: { invoice: { sender_id: sender.id, amount: '' } }
      end.not_to change(Transaction, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Amount must be greater than 0' })
    end

    it 'returns 422 when the amount is not positive', :aggregate_failures do
      sign_in user
      post "/api/v1/cards/#{card.id}/invoice", params: { invoice: { sender_id: sender.id, amount: '-10.00' } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Amount must be greater than 0' })
      expect(sender.reload.balance).to eq(500)
    end

    it 'returns 422 when the sender is blank', :aggregate_failures do
      sign_in user
      post "/api/v1/cards/#{card.id}/invoice", params: { invoice: { amount: '100.00' } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to eq({ 'error' => "Sender can't be blank" })
    end

    it 'returns 404 when the card belongs to another user', :aggregate_failures do
      other_card = create(:account, :card, user: other_user, balance: 0)

      sign_in user

      expect do
        post "/api/v1/cards/#{other_card.id}/invoice",
             params: { invoice: { sender_id: sender.id, amount: '100.00' } }
      end.not_to change(Transaction, :count)

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
      expect(sender.reload.balance).to eq(500)
    end

    it 'returns 404 when the sender account belongs to another user', :aggregate_failures do
      other_sender = create(:account, user: other_user, balance: 500)

      sign_in user

      expect do
        post "/api/v1/cards/#{card.id}/invoice",
             params: { invoice: { sender_id: other_sender.id, amount: '100.00' } }
      end.not_to change(Transaction, :count)

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
      expect(other_sender.reload.balance).to eq(500)
      expect(card.reload.balance).to eq(0)
    end

    it 'returns 404 when the card does not exist' do
      sign_in user
      post '/api/v1/cards/0/invoice', params: { invoice: { sender_id: sender.id, amount: '100.00' } }

      expect(response).to have_http_status(:not_found)
    end

    it 'returns 401 when not authenticated' do
      post "/api/v1/cards/#{card.id}/invoice", params: { invoice: { sender_id: sender.id, amount: '100.00' } }

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
