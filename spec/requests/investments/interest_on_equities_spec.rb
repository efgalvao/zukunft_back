require 'rails_helper'

RSpec.describe 'Investments::InterestOnEquities', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:account) { create(:account, user: user) }
  let(:investment) { create(:investment, :variable, account: account, name: 'PETR4', kind: 'stock') }
  let(:other_investment) { create(:investment, :variable, account: create(:account, user: other_user)) }

  describe 'GET /api/v1/investments/:investment_id/interest_on_equities' do
    it 'lists the interests on equity of the investment ordered by the most recent', :aggregate_failures do
      older = create(:interest_on_equity, investment: investment, date: Date.current - 2.days, amount: 1.5)
      newer = create(:interest_on_equity, investment: investment, date: Date.current, amount: 2.5)
      create(:interest_on_equity, investment: other_investment)

      sign_in user
      get "/api/v1/investments/#{investment.id}/interest_on_equities"

      expect(response).to have_http_status(:ok)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response.map { |item| item['id'] }).to eq([newer.id.to_s, older.id.to_s])
      expect(parsed_response.first['type']).to eq('interest_on_equity')
      expect(parsed_response.first['attributes']).to include('amount' => '2.50')
    end

    it 'returns 404 for an investment of another user' do
      sign_in user
      get "/api/v1/investments/#{other_investment.id}/interest_on_equities"

      expect(response).to have_http_status(:not_found)
    end

    it 'returns 401 when unauthenticated' do
      get "/api/v1/investments/#{investment.id}/interest_on_equities"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/investments/:investment_id/interest_on_equities' do
    it 'creates the interest on equity and the income transaction', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/investments/#{investment.id}/interest_on_equities", params: { interest_on_equity: {
          date: Date.current.to_s, amount: '3.50'
        } }
      end.to change(Investments::InterestOnEquity, :count).by(1)
                                                          .and change(Transaction::Income, :count).by(1)

      expect(response).to have_http_status(:created)
      expect(Transaction::Income.last.category).to have_attributes(user_id: user.id, kind: 'earning')

      parsed_response = JSON.parse(response.body)
      expect(parsed_response['type']).to eq('interest_on_equity')
      expect(parsed_response['attributes']).to include('amount' => '3.50', 'date' => Date.current.to_s)
    end

    it 'returns 422 when the date is invalid', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/investments/#{investment.id}/interest_on_equities", params: { interest_on_equity: {
          date: 'data-invalida', amount: '3.50'
        } }
      end.not_to change(Investments::InterestOnEquity, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to eq({ 'date' => ['não pode ficar em branco'] })
    end

    it 'returns 404 for an investment of another user', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/investments/#{other_investment.id}/interest_on_equities", params: { interest_on_equity: {
          date: Date.current.to_s, amount: '3.50'
        } }
      end.not_to change(Investments::InterestOnEquity, :count)

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
    end

    it 'returns 401 when unauthenticated' do
      post "/api/v1/investments/#{investment.id}/interest_on_equities", params: { interest_on_equity: { amount: '3.50' } }

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
