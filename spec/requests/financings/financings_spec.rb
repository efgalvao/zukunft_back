require 'rails_helper'

RSpec.describe 'Financings', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let!(:financing) do
    create(:financing, user: user, name: 'Financiamento', borrowed_value: 1500, installments: 24)
  end
  let!(:other_financing) { create(:financing, user: other_user) }

  describe 'GET /api/v1/financings' do
    it 'lists only the financings of the current user', :aggregate_failures do
      sign_in user
      get '/api/v1/financings'

      expect(response).to have_http_status(:ok)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response.map { |item| item['id'] }).to eq([financing.id.to_s])
      expect(parsed_response.first['type']).to eq('financing')
      expect(parsed_response.first['attributes']).to include(
        'name' => 'Financiamento',
        'installments' => 24,
        'user_id' => user.id,
        'borrowed_value' => '1500.00'
      )
    end

    it 'returns 401 when unauthenticated' do
      get '/api/v1/financings'

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'GET /api/v1/financings/:id' do
    let!(:older_payment) do
      create(:payment, financing: financing, payment_date: Date.current - 2.days, amortization: 100, interest: 10)
    end
    let!(:newer_payment) do
      create(:payment, financing: financing, payment_date: Date.current, amortization: 200.5)
    end

    it 'returns the financing with its payments ordered by the most recent', :aggregate_failures do
      sign_in user
      get "/api/v1/financings/#{financing.id}"

      expect(response).to have_http_status(:ok)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response['type']).to eq('financing')
      expect(parsed_response['attributes']['borrowed_value']).to eq('1500.00')

      payments = parsed_response['attributes']['payments']
      expect(payments.map { |payment| payment['id'] }).to eq([newer_payment.id.to_s, older_payment.id.to_s])
      expect(payments.first['type']).to eq('payment')
      expect(payments.first['attributes']).to include(
        'financing_id' => financing.id,
        'payment_date' => Date.current.to_s,
        'amortization' => '200.50'
      )
      expect(payments.last['attributes']['amortization']).to eq('100.00')
    end

    it 'returns 404 for a financing of another user', :aggregate_failures do
      sign_in user
      get "/api/v1/financings/#{other_financing.id}"

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
    end

    it 'returns 404 for a nonexistent financing' do
      sign_in user
      get '/api/v1/financings/0'

      expect(response).to have_http_status(:not_found)
    end

    it 'returns 401 when unauthenticated' do
      get "/api/v1/financings/#{financing.id}"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/financings' do
    it 'creates a financing for the current user ignoring the payload user_id', :aggregate_failures do
      sign_in user

      expect do
        post '/api/v1/financings', params: {
          financing: { name: 'Novo', borrowed_value: '2500.00', installments: 12, user_id: other_user.id }
        }
      end.to change(user.financings, :count).by(1)

      expect(response).to have_http_status(:created)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response['type']).to eq('financing')
      expect(parsed_response['attributes']).to include(
        'name' => 'Novo',
        'borrowed_value' => '2500.00',
        'installments' => 12,
        'user_id' => user.id
      )
      expect(Financings::Financing.find(parsed_response['id']).user_id).to eq(user.id)
    end

    it 'returns 422 when the name is blank', :aggregate_failures do
      sign_in user

      expect do
        post '/api/v1/financings', params: { financing: { name: '', borrowed_value: '10.00', installments: 1 } }
      end.not_to change(Financings::Financing, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to include('name' => ['não pode ficar em branco'])
    end

    it 'returns 422 when the installments are not numeric', :aggregate_failures do
      sign_in user

      expect do
        post '/api/v1/financings', params: { financing: { name: 'Novo', borrowed_value: '10.00', installments: '' } }
      end.not_to change(Financings::Financing, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to include('installments' => ['não é um número'])
    end

    it 'returns 401 when unauthenticated' do
      post '/api/v1/financings', params: { financing: { name: 'Novo', borrowed_value: '10.00', installments: 1 } }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'PATCH /api/v1/financings/:id' do
    it 'updates the financing', :aggregate_failures do
      sign_in user
      patch "/api/v1/financings/#{financing.id}", params: {
        financing: { name: 'Atualizado', borrowed_value: '900.50', installments: 10 }
      }

      expect(response).to have_http_status(:ok)

      financing.reload
      expect(financing.name).to eq('Atualizado')
      expect(financing.installments).to eq(10)
      expect(financing.borrowed_value).to eq(900.5)
      expect(JSON.parse(response.body)['attributes']['borrowed_value']).to eq('900.50')
    end

    it 'returns 422 when the name is blank', :aggregate_failures do
      sign_in user
      patch "/api/v1/financings/#{financing.id}", params: { financing: { name: '' } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to include('name' => ['não pode ficar em branco'])
      expect(financing.reload.name).to eq('Financiamento')
    end

    it 'returns 404 for a financing of another user' do
      sign_in user
      patch "/api/v1/financings/#{other_financing.id}", params: { financing: { name: 'Atualizado' } }

      expect(response).to have_http_status(:not_found)
    end

    it 'returns 401 when unauthenticated' do
      patch "/api/v1/financings/#{financing.id}", params: { financing: { name: 'Atualizado' } }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'DELETE /api/v1/financings/:id' do
    it 'removes the financing and its payments', :aggregate_failures do
      create(:payment, financing: financing)
      sign_in user
      expect { delete "/api/v1/financings/#{financing.id}" }.to change(Financings::Financing, :count).by(-1)

      expect(response).to have_http_status(:no_content)
      expect(Financings::Payment.where(financing_id: financing.id)).to be_empty
    end

    it 'returns 404 for a financing of another user' do
      sign_in user
      delete "/api/v1/financings/#{other_financing.id}"

      expect(response).to have_http_status(:not_found)
    end

    it 'returns 401 when unauthenticated' do
      delete "/api/v1/financings/#{financing.id}"

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
