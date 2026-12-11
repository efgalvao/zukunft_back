require 'rails_helper'

RSpec.describe 'Investments::Positions', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:account) { create(:account, user: user) }
  let(:investment) do
    create(:investment, :variable, account: account, name: 'PETR4', kind: 'stock',
                                   current_amount: 10, shares_total: 10)
  end
  let(:other_investment) { create(:investment, :variable, account: create(:account, user: other_user)) }

  describe 'GET /api/v1/investments/:investment_id/positions' do
    it 'lists the positions of the investment ordered by the most recent', :aggregate_failures do
      older = create(:position, positionable: investment, date: Date.current - 2.days, amount: 9.5, shares: 10)
      newer = create(:position, positionable: investment, date: Date.current, amount: 12.5, shares: 10)
      create(:position, positionable: other_investment)

      sign_in user
      get "/api/v1/investments/#{investment.id}/positions"

      expect(response).to have_http_status(:ok)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response.map { |item| item['id'] }).to eq([newer.id.to_s, older.id.to_s])
      expect(parsed_response.first['type']).to eq('position')
      expect(parsed_response.first['attributes']).to include('amount' => '12.50', 'shares' => 10)
    end

    it 'returns 404 for an investment of another user' do
      sign_in user
      get "/api/v1/investments/#{other_investment.id}/positions"

      expect(response).to have_http_status(:not_found)
    end

    it 'returns 401 when unauthenticated' do
      get "/api/v1/investments/#{investment.id}/positions"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/investments/:investment_id/positions' do
    it 'creates the position and updates the investment amount', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/investments/#{investment.id}/positions", params: { position: {
          date: Date.current.to_s, amount: '12.50', shares: 10
        } }
      end.to change(Investments::Position, :count).by(1)

      expect(response).to have_http_status(:created)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response['type']).to eq('position')
      expect(parsed_response['attributes']).to include('amount' => '12.50', 'date' => Date.current.to_s)
      expect(investment.reload.current_amount).to eq(12.5)
    end

    it 'returns 422 when the date is invalid', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/investments/#{investment.id}/positions", params: { position: {
          date: '31/02/2026', amount: '12.50', shares: 10
        } }
      end.not_to change(Investments::Position, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to have_key('error')
    end

    it 'returns 404 for an investment of another user', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/investments/#{other_investment.id}/positions", params: { position: {
          date: Date.current.to_s, amount: '12.50', shares: 10
        } }
      end.not_to change(Investments::Position, :count)

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
    end

    it 'returns 401 when unauthenticated' do
      post "/api/v1/investments/#{investment.id}/positions", params: { position: { amount: '12.50' } }

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
