require 'rails_helper'

RSpec.describe 'Investments::Dividends', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:account) { create(:account, user: user) }
  let(:investment) do
    create(:investment, :variable, account: account, name: 'PETR4', kind: 'stock', shares_total: 10)
  end
  let(:other_investment) { create(:investment, :variable, account: create(:account, user: other_user)) }

  describe 'GET /api/v1/investments/:investment_id/dividends' do
    it 'lists the dividends of the investment ordered by the most recent', :aggregate_failures do
      older = create(:dividend, investment: investment, date: Date.current - 2.days, amount: 1.5, shares: 10)
      newer = create(:dividend, investment: investment, date: Date.current, amount: 2.5, shares: 10)
      create(:dividend, investment: other_investment)

      sign_in user
      get "/api/v1/investments/#{investment.id}/dividends"

      expect(response).to have_http_status(:ok)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response.map { |item| item['id'] }).to eq([newer.id.to_s, older.id.to_s])
      expect(parsed_response.first['type']).to eq('dividend')
      expect(parsed_response.first['attributes']).to include('amount' => '2.50', 'shares' => 10)
    end

    it 'returns 404 for an investment of another user' do
      sign_in user
      get "/api/v1/investments/#{other_investment.id}/dividends"

      expect(response).to have_http_status(:not_found)
    end

    it 'returns 401 when unauthenticated' do
      get "/api/v1/investments/#{investment.id}/dividends"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/investments/:investment_id/dividends' do
    it 'creates the dividend and the income transaction', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/investments/#{investment.id}/dividends", params: { dividend: {
          date: Date.current.to_s, amount: '2.50', shares: 10
        } }
      end.to change(Investments::Dividend, :count).by(1)
                                                  .and change(Transaction::Income, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(Transaction::Income.last.category).to have_attributes(user_id: user.id, kind: 'earning')

      parsed_response = JSON.parse(response.body)
      expect(parsed_response['type']).to eq('dividend')
      expect(parsed_response['attributes']).to include(
        'amount' => '2.50', 'shares' => 10, 'date' => Date.current.to_s
      )
    end

    it 'returns 404 for an investment of another user', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/investments/#{other_investment.id}/dividends", params: { dividend: {
          date: Date.current.to_s, amount: '2.50', shares: 10
        } }
      end.not_to change(Investments::Dividend, :count)

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
    end

    it 'returns 401 when unauthenticated' do
      post "/api/v1/investments/#{investment.id}/dividends", params: { dividend: { amount: '2.50' } }

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
