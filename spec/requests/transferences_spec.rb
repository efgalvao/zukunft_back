require 'rails_helper'

RSpec.describe 'Transferences', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let!(:sender) { create(:account, user: user, name: 'Checking', balance: 500) }
  let!(:receiver) { create(:account, user: user, name: 'Savings', balance: 100) }

  describe 'GET /api/v1/transferences' do
    let!(:older_transference) do
      create(:transference, user: user, sender_id: sender.id, receiver_id: receiver.id,
                            amount: 50, date: Date.current - 1.day)
    end
    let!(:newer_transference) do
      create(:transference, user: user, sender_id: sender.id, receiver_id: receiver.id,
                            amount: 120, date: Date.current)
    end
    let!(:other_user_transference) do
      other_sender = create(:account, user: other_user)
      other_receiver = create(:account, user: other_user)
      create(:transference, user: other_user, sender_id: other_sender.id, receiver_id: other_receiver.id)
    end

    it 'lists only the transferences of the current user ordered by the most recent', :aggregate_failures do
      sign_in user
      get '/api/v1/transferences'

      expect(response).to have_http_status(:ok)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response.map { |transference| transference['id'] })
        .to eq([newer_transference.id.to_s, older_transference.id.to_s])
      expect(parsed_response.map { |transference| transference['id'] })
        .not_to include(other_user_transference.id.to_s)
    end

    it 'returns the serialized attributes of each transference', :aggregate_failures do
      sign_in user
      get '/api/v1/transferences'

      parsed_transference = JSON.parse(response.body).first
      expect(parsed_transference['type']).to eq('transference')
      expect(parsed_transference['attributes']).to include(
        'sender_id' => sender.id,
        'receiver_id' => receiver.id,
        'user_id' => user.id,
        'date' => Date.current.to_s,
        'amount' => '120.00',
        'sender_name' => 'Checking',
        'receiver_name' => 'Savings'
      )
    end

    it 'returns 401 when not authenticated' do
      get '/api/v1/transferences'

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/transferences' do
    let(:transference_attributes) do
      { sender_id: sender.id, receiver_id: receiver.id, amount: '100.00', date: '2026-12-11' }
    end

    it 'creates the transference and moves the amount between the accounts', :aggregate_failures do
      sign_in user

      expect do
        post '/api/v1/transferences', params: { transference: transference_attributes }
      end.to change(Transference, :count).by(1).and change(Transaction::Transference, :count).by(2)

      expect(response).to have_http_status(:created)
      expect(sender.reload.balance).to eq(400)
      expect(receiver.reload.balance).to eq(200)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response['type']).to eq('transference')
      expect(parsed_response['attributes']).to include(
        'sender_id' => sender.id,
        'receiver_id' => receiver.id,
        'user_id' => user.id,
        'date' => '2026-12-11',
        'amount' => '100.00',
        'sender_name' => 'Checking',
        'receiver_name' => 'Savings'
      )
    end

    it 'defaults the date to today when it is not informed', :aggregate_failures do
      sign_in user
      post '/api/v1/transferences', params: { transference: transference_attributes.except(:date) }

      expect(response).to have_http_status(:created)
      expect(JSON.parse(response.body)['attributes']['date']).to eq(Date.current.to_s)
    end

    it 'returns 422 when the amount is blank', :aggregate_failures do
      sign_in user

      expect do
        post '/api/v1/transferences', params: { transference: transference_attributes.merge(amount: '') }
      end.not_to change(Transference, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Amount must be greater than 0' })
      expect(sender.reload.balance).to eq(500)
      expect(receiver.reload.balance).to eq(100)
    end

    it 'returns 422 when the amount is zero', :aggregate_failures do
      sign_in user

      expect do
        post '/api/v1/transferences', params: { transference: transference_attributes.merge(amount: '0.00') }
      end.not_to change(Transference, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Amount must be greater than 0' })
    end

    it 'returns 422 when the amount is negative', :aggregate_failures do
      sign_in user

      expect do
        post '/api/v1/transferences', params: { transference: transference_attributes.merge(amount: '-10.00') }
      end.not_to change(Transference, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Amount must be greater than 0' })
    end

    it 'returns 422 when the sender and the receiver are the same account', :aggregate_failures do
      sign_in user

      expect do
        post '/api/v1/transferences', params: { transference: transference_attributes.merge(receiver_id: sender.id) }
      end.not_to change(Transference, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Accounts must be different' })
      expect(sender.reload.balance).to eq(500)
    end

    it 'returns 404 when the sender belongs to another user', :aggregate_failures do
      other_sender = create(:account, user: other_user, balance: 500)

      sign_in user

      expect do
        post '/api/v1/transferences',
             params: { transference: transference_attributes.merge(sender_id: other_sender.id) }
      end.not_to change(Transference, :count)

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
      expect(other_sender.reload.balance).to eq(500)
      expect(receiver.reload.balance).to eq(100)
    end

    it 'returns 404 when the receiver belongs to another user', :aggregate_failures do
      other_receiver = create(:account, user: other_user, balance: 100)

      sign_in user

      expect do
        post '/api/v1/transferences',
             params: { transference: transference_attributes.merge(receiver_id: other_receiver.id) }
      end.not_to change(Transference, :count)

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
      expect(sender.reload.balance).to eq(500)
      expect(other_receiver.reload.balance).to eq(100)
    end

    it 'returns 404 when the sender does not exist', :aggregate_failures do
      sign_in user
      post '/api/v1/transferences', params: { transference: transference_attributes.merge(sender_id: 0) }

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
    end

    it 'returns 401 when not authenticated' do
      post '/api/v1/transferences', params: { transference: transference_attributes }

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
