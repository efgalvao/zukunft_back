require 'rails_helper'

RSpec.describe 'Investments::Negotiations', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:account) { create(:account, user: user) }
  let(:investment) do
    create(:variable_investment, account: account, name: 'PETR4',
                                 invested_amount: 100, current_amount: 10, shares_total: 10)
  end
  let(:other_investment) { create(:variable_investment, account: create(:account, user: other_user)) }

  before { create(:category, id: primary_income_category_id, user: user) }

  describe 'GET /api/v1/investments/:investment_id/negotiations' do
    it 'lists the negotiations of the investment ordered by the most recent', :aggregate_failures do
      older = create(:negotiation, negotiable: investment, kind: 'buy', date: Date.current - 2.days,
                                   amount: 9.5, shares: 1)
      newer = create(:negotiation, negotiable: investment, kind: 'sell', date: Date.current,
                                   amount: 11.5, shares: 2)
      create(:negotiation, negotiable: other_investment, kind: 'buy')

      sign_in user
      get "/api/v1/investments/#{investment.id}/negotiations"

      expect(response).to have_http_status(:ok)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response.map { |item| item['id'] }).to eq([newer.id.to_s, older.id.to_s])
      expect(parsed_response.first['type']).to eq('negotiation')
      expect(parsed_response.first['attributes']).to include(
        'kind' => 'sell', 'amount' => '11.50', 'shares' => 2,
        'negotiable_id' => investment.id, 'negotiable_type' => 'Investments::Investment'
      )
    end

    it 'returns 404 for an investment of another user', :aggregate_failures do
      sign_in user
      get "/api/v1/investments/#{other_investment.id}/negotiations"

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
    end

    it 'returns 401 when unauthenticated' do
      get "/api/v1/investments/#{investment.id}/negotiations"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/investments/:investment_id/negotiations' do
    it 'creates a buy negotiation and the investment transaction', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/investments/#{investment.id}/negotiations", params: { negotiation: {
          kind: 'buy', date: Date.current.to_s, amount: '10.50', shares: 2
        } }
      end.to change(Investments::Negotiation, :count).by(1)
                                                     .and change(Transaction::Investment, :count).by(1)

      expect(response).to have_http_status(:created)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response['type']).to eq('negotiation')
      expect(parsed_response['attributes']).to include(
        'kind' => 'buy', 'amount' => '10.50', 'shares' => 2,
        'date' => Date.current.to_s, 'negotiable_id' => investment.id
      )
      expect(investment.reload.shares_total).to eq(12)
    end

    it 'returns 422 when the kind is not supported', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/investments/#{investment.id}/negotiations", params: { negotiation: {
          kind: 'hold', date: Date.current.to_s, amount: '10.50', shares: 2
        } }
      end.not_to change(Investments::Negotiation, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to eq(
        { 'error' => 'Tipo de negociação inválido (use buy, sell ou liquidate)' }
      )
    end

    it 'returns 404 for an investment of another user', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/investments/#{other_investment.id}/negotiations", params: { negotiation: {
          kind: 'buy', date: Date.current.to_s, amount: '10.50', shares: 2
        } }
      end.not_to change(Investments::Negotiation, :count)

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
    end

    it 'returns 401 when unauthenticated' do
      post "/api/v1/investments/#{investment.id}/negotiations", params: { negotiation: { kind: 'buy' } }

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
