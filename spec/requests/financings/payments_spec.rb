require 'rails_helper'

RSpec.describe 'Payments', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let!(:financing) { create(:financing, user: user) }
  let!(:other_financing) { create(:financing, user: other_user) }

  describe 'POST /api/v1/financings/:financing_id/payments' do
    it 'creates an ordinary payment with the next parcel and the default date', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/financings/#{financing.id}/payments", params: {
          payment: { ordinary: true, paid_parcels: 1, amortization: '125.00', interest: '15.5' }
        }
      end.to change(financing.payments, :count).by(1)

      expect(response).to have_http_status(:created)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response['type']).to eq('payment')
      expect(parsed_response['attributes']).to include(
        'financing_id' => financing.id,
        'ordinary' => true,
        'parcel' => 1,
        'paid_parcels' => 1,
        'payment_date' => Date.current.to_s,
        'amortization' => '125.00',
        'interest' => '15.50',
        'fees' => '0.00'
      )
    end

    it 'increments the parcel for a new ordinary payment', :aggregate_failures do
      create(:payment, financing: financing, ordinary: true, parcel: 1, payment_date: Date.current)
      sign_in user

      post "/api/v1/financings/#{financing.id}/payments", params: { payment: { ordinary: true, paid_parcels: 1 } }

      expect(response).to have_http_status(:created)
      expect(JSON.parse(response.body)['attributes']['parcel']).to eq(2)
    end

    it 'creates an extraordinary payment with parcel zero', :aggregate_failures do
      sign_in user

      post "/api/v1/financings/#{financing.id}/payments", params: { payment: { ordinary: false, paid_parcels: 1 } }

      expect(response).to have_http_status(:created)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response['attributes']).to include('ordinary' => false, 'parcel' => 0)
    end

    it 'returns 422 when the paid parcels are negative', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/financings/#{financing.id}/payments", params: { payment: { paid_parcels: -1 } }
      end.not_to change(Financings::Payment, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to include('paid_parcels' => ['deve ser maior ou igual a 0'])
    end

    it 'returns 404 when the financing belongs to another user', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/financings/#{other_financing.id}/payments", params: { payment: { paid_parcels: 1 } }
      end.not_to change(Financings::Payment, :count)

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
    end

    it 'returns 404 when the financing does not exist' do
      sign_in user
      post '/api/v1/financings/0/payments', params: { payment: { paid_parcels: 1 } }

      expect(response).to have_http_status(:not_found)
    end

    it 'returns 401 when unauthenticated' do
      post "/api/v1/financings/#{financing.id}/payments", params: { payment: { paid_parcels: 1 } }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'PATCH /api/v1/financings/:financing_id/payments/:id' do
    let!(:payment) do
      create(
        :payment,
        financing: financing,
        ordinary: true,
        parcel: 3,
        paid_parcels: 2,
        payment_date: Date.current - 1.day,
        amortization: 100,
        interest: 10,
        fees: 5
      )
    end

    it 'updates only the informed fields', :aggregate_failures do
      sign_in user
      patch "/api/v1/financings/#{financing.id}/payments/#{payment.id}", params: {
        payment: { amortization: '250.75' }
      }

      expect(response).to have_http_status(:ok)

      payment.reload
      expect(payment.amortization).to eq(250.75)
      expect(payment.parcel).to eq(3)
      expect(payment.paid_parcels).to eq(2)
      expect(payment.payment_date).to eq(Date.current - 1.day)
      expect(payment.interest).to eq(10)
      expect(payment.fees).to eq(5)
      expect(payment.ordinary).to be true
      expect(JSON.parse(response.body)['attributes']['amortization']).to eq('250.75')
    end

    it 'updates the payment date when informed', :aggregate_failures do
      sign_in user
      patch "/api/v1/financings/#{financing.id}/payments/#{payment.id}", params: {
        payment: { payment_date: '2026-01-15' }
      }

      expect(response).to have_http_status(:ok)
      expect(payment.reload.payment_date).to eq(Date.new(2026, 1, 15))
    end

    it 'returns 422 when the paid parcels are negative', :aggregate_failures do
      sign_in user
      patch "/api/v1/financings/#{financing.id}/payments/#{payment.id}", params: {
        payment: { paid_parcels: -1 }
      }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to include('paid_parcels' => ['deve ser maior ou igual a 0'])
      expect(payment.reload.paid_parcels).to eq(2)
    end

    it 'returns 422 when the payment date is blank', :aggregate_failures do
      sign_in user
      patch "/api/v1/financings/#{financing.id}/payments/#{payment.id}", params: {
        payment: { payment_date: '' }
      }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to include('payment_date' => ['não pode ficar em branco'])
    end

    it 'returns 404 when the payment belongs to another financing', :aggregate_failures do
      other_payment = create(:payment, financing: other_financing)
      sign_in user
      patch "/api/v1/financings/#{financing.id}/payments/#{other_payment.id}", params: {
        payment: { amortization: '1.00' }
      }

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
    end

    it 'returns 401 when unauthenticated' do
      patch "/api/v1/financings/#{financing.id}/payments/#{payment.id}", params: {
        payment: { amortization: '1.00' }
      }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'DELETE /api/v1/financings/:financing_id/payments/:id' do
    let!(:payment) { create(:payment, financing: financing) }

    it 'removes the payment', :aggregate_failures do
      sign_in user
      expect { delete "/api/v1/financings/#{financing.id}/payments/#{payment.id}" }
        .to change(Financings::Payment, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it 'returns 404 when the payment belongs to another financing' do
      other_payment = create(:payment, financing: other_financing)
      sign_in user
      delete "/api/v1/financings/#{financing.id}/payments/#{other_payment.id}"

      expect(response).to have_http_status(:not_found)
    end

    it 'returns 401 when unauthenticated' do
      delete "/api/v1/financings/#{financing.id}/payments/#{payment.id}"

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
