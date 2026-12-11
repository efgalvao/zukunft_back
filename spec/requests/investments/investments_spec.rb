require 'rails_helper'

RSpec.describe 'Investments', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:account) { create(:account, user: user) }
  let(:other_account) { create(:account, user: other_user) }

  let!(:stock_investment) do
    create(:investment, :variable, account: account, name: 'PETR4', kind: 'stock', bucket: 'freedom',
                                   invested_amount: 100, current_amount: 15, shares_total: 10)
  end

  let!(:fixed_investment) do
    create(:investment, account: account, name: 'CDB', kind: 'fixed', bucket: 'emergency',
                        invested_amount: 500, current_amount: 550, shares_total: 0)
  end

  describe 'GET /api/v1/investments' do
    it 'lists only the investments of the current user that are not released', :aggregate_failures do
      create(:investment, :released, account: account, name: 'Liquidado')
      create(:investment, account: other_account, name: 'De outro usuário')

      sign_in user
      get '/api/v1/investments'

      expect(response).to have_http_status(:ok)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response.map { |item| item['id'] }.sort).to eq([stock_investment.id.to_s,
                                                                    fixed_investment.id.to_s].sort)
    end

    it 'serializes the investment attributes', :aggregate_failures do
      sign_in user
      get '/api/v1/investments'

      stock = JSON.parse(response.body).find { |item| item['id'] == stock_investment.id.to_s }

      expect(stock['type']).to eq('investment')
      expect(stock['attributes']).to include(
        'name' => 'PETR4',
        'account_id' => account.id,
        'kind' => 'stock',
        'bucket' => 'freedom',
        'released' => false,
        'shares_total' => 10,
        'investment_type' => 'Investments::VariableInvestment',
        'asset_class' => 'variable',
        'invested_amount' => '100.00',
        'current_amount' => '15.00',
        'balance' => '150.00',
        'average_price' => '10.00'
      )
      expect(stock['links']['self']).to eq("/api/v1/investments/#{stock_investment.id}")
    end

    it 'returns 401 when unauthenticated' do
      get '/api/v1/investments'

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'GET /api/v1/investments/:id' do
    before do
      create(:negotiation, negotiable: stock_investment, kind: 'buy', date: Date.current, amount: 10.5, shares: 1)
      create(:position, positionable: stock_investment, date: Date.current, amount: 15, shares: 10)
      create(:dividend, investment: stock_investment, date: Date.current, amount: 2.5, shares: 10)
      create(:interest_on_equity, investment: stock_investment, date: Date.current, amount: 1.5)
    end

    it 'returns the investment detail with the nested collections', :aggregate_failures do
      sign_in user
      get "/api/v1/investments/#{stock_investment.id}"

      expect(response).to have_http_status(:ok)

      parsed_response = JSON.parse(response.body)
      attributes = parsed_response['attributes']

      expect(parsed_response['id']).to eq(stock_investment.id.to_s)
      expect(attributes['name']).to eq('PETR4')
      expect(attributes['negotiations'].first['attributes']).to include(
        'kind' => 'buy', 'amount' => '10.50', 'shares' => 1,
        'negotiable_id' => stock_investment.id
      )
      expect(attributes['positions'].first['attributes']).to include('amount' => '15.00', 'shares' => 10)
      expect(attributes['dividends'].first['attributes']).to include('amount' => '2.50', 'shares' => 10)
      expect(attributes['interests_on_equities'].first['attributes']).to include('amount' => '1.50')
      expect(attributes['monthly_reports']).to eq([])
      expect(attributes['current_month_report']).to include(
        'reference_date' => Date.current.beginning_of_month.to_s
      )
    end

    it 'returns 404 for an investment of another user', :aggregate_failures do
      other_investment = create(:investment, account: other_account)

      sign_in user
      get "/api/v1/investments/#{other_investment.id}"

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
    end

    it 'returns 404 for a nonexistent investment' do
      sign_in user
      get '/api/v1/investments/0'

      expect(response).to have_http_status(:not_found)
    end

    it 'returns 401 when unauthenticated' do
      get "/api/v1/investments/#{stock_investment.id}"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/investments' do
    it 'creates a variable investment in an account of the current user', :aggregate_failures do
      sign_in user

      expect do
        post '/api/v1/investments', params: { investment: {
          name: 'VALE3', account_id: account.id, type: 'VariableInvestment',
          invested_amount: '100.00', current_amount: '110.00', shares_total: 10,
          kind: 'stock', bucket: 'freedom'
        } }
      end.to change(Investments::Investment, :count).by(1)

      expect(response).to have_http_status(:created)

      attributes = JSON.parse(response.body)['attributes']
      expect(attributes).to include(
        'name' => 'VALE3',
        'investment_type' => 'Investments::VariableInvestment',
        'asset_class' => 'variable',
        'shares_total' => 10,
        'balance' => '1100.00',
        'average_price' => '10.00'
      )
    end

    it 'creates a fixed investment when type is FixedInvestment', :aggregate_failures do
      sign_in user

      post '/api/v1/investments', params: { investment: {
        name: 'Tesouro Selic', account_id: account.id, type: 'FixedInvestment',
        invested_amount: '1000.00', current_amount: '1010.00', shares_total: 0,
        kind: 'fixed', bucket: 'emergency'
      } }

      expect(response).to have_http_status(:created)

      attributes = JSON.parse(response.body)['attributes']
      expect(attributes).to include('investment_type' => 'Investments::FixedInvestment', 'asset_class' => 'fixed')
    end

    it 'returns 422 when the name is blank', :aggregate_failures do
      sign_in user

      post '/api/v1/investments', params: { investment: {
        name: '', account_id: account.id, type: 'VariableInvestment',
        invested_amount: '100.00', current_amount: '110.00', kind: 'stock'
      } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to eq({ 'name' => ['não pode ficar em branco'] })
    end

    it 'returns 422 when the kind is not supported', :aggregate_failures do
      sign_in user

      post '/api/v1/investments', params: { investment: {
        name: 'Ativo estranho', account_id: account.id, type: 'VariableInvestment',
        invested_amount: '100.00', current_amount: '110.00', kind: 'bitcoin'
      } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to have_key('error')
    end

    it 'returns 404 when the account belongs to another user', :aggregate_failures do
      sign_in user

      expect do
        post '/api/v1/investments', params: { investment: {
          name: 'Invasão', account_id: other_account.id, type: 'VariableInvestment',
          invested_amount: '100.00', current_amount: '110.00', kind: 'stock'
        } }
      end.not_to change(Investments::Investment, :count)

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
    end

    it 'returns 401 when unauthenticated' do
      post '/api/v1/investments', params: { investment: { name: 'VALE3', type: 'VariableInvestment' } }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'PATCH /api/v1/investments/:id' do
    it 'updates the investment of the current user', :aggregate_failures do
      sign_in user
      patch "/api/v1/investments/#{stock_investment.id}", params: { investment: { name: 'PETR4 FII' } }

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)['attributes']['name']).to eq('PETR4 FII')
      expect(stock_investment.reload.name).to eq('PETR4 FII')
    end

    it 'returns 422 when the name is already used in the same account', :aggregate_failures do
      sign_in user
      patch "/api/v1/investments/#{stock_investment.id}", params: { investment: { name: fixed_investment.name } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to eq({ 'name' => ['já está em uso'] })
    end

    it 'returns 404 for an investment of another user', :aggregate_failures do
      other_investment = create(:investment, account: other_account)

      sign_in user
      patch "/api/v1/investments/#{other_investment.id}", params: { investment: { name: 'Invasão' } }

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
    end

    it 'returns 404 when moving the investment to an account of another user', :aggregate_failures do
      sign_in user
      patch "/api/v1/investments/#{stock_investment.id}", params: { investment: { account_id: other_account.id } }

      expect(response).to have_http_status(:not_found)
      expect(stock_investment.reload.account_id).to eq(account.id)
    end

    it 'returns 401 when unauthenticated' do
      patch "/api/v1/investments/#{stock_investment.id}", params: { investment: { name: 'PETR4 FII' } }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/investments/:id/update_quote' do
    before do
      allow(Quotes::FetchQuoteData).to receive(:call).with('PETR4')
                                                     .and_return({ value: 32.5, date: Date.current.to_s })
    end

    it 'creates a position with the fetched quote and updates the current amount', :aggregate_failures do
      sign_in user

      expect do
        post "/api/v1/investments/#{stock_investment.id}/update_quote"
      end.to change(Investments::Position, :count).by(1)

      expect(response).to have_http_status(:ok)
      expect(stock_investment.reload.current_amount).to eq(32.5)

      attributes = JSON.parse(response.body)['attributes']
      expect(attributes['current_amount']).to eq('32.50')
      expect(attributes['positions'].first['attributes']).to include('amount' => '32.50')
    end

    it 'returns 422 when the ticker is invalid', :aggregate_failures do
      allow(Quotes::FetchQuoteData).to receive(:call)
        .and_raise(BrApi::FetchStockQuote::InvalidTickerError.new('Ticker PETR4 não encontrado ou inválido.'))

      sign_in user
      post "/api/v1/investments/#{stock_investment.id}/update_quote"

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Ticker PETR4 não encontrado ou inválido.' })
    end

    it 'returns 404 for an investment of another user' do
      other_investment = create(:investment, :variable, account: other_account)

      sign_in user
      post "/api/v1/investments/#{other_investment.id}/update_quote"

      expect(response).to have_http_status(:not_found)
    end

    it 'returns 401 when unauthenticated' do
      post "/api/v1/investments/#{stock_investment.id}/update_quote"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/investments/:id/liquidate' do
    it 'marks the investment as released', :aggregate_failures do
      sign_in user
      post "/api/v1/investments/#{stock_investment.id}/liquidate"

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)['attributes']['released']).to be(true)
      expect(stock_investment.reload.released).to be(true)
    end

    it 'keeps the released investment visible in the detail of the current user', :aggregate_failures do
      stock_investment.update!(released: true)

      sign_in user
      get "/api/v1/investments/#{stock_investment.id}"

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)['attributes']['released']).to be(true)
    end

    it 'returns 404 for an investment of another user' do
      other_investment = create(:investment, account: other_account, released: false)

      sign_in user
      post "/api/v1/investments/#{other_investment.id}/liquidate"

      expect(response).to have_http_status(:not_found)
      expect(other_investment.reload.released).to be(false)
    end

    it 'returns 401 when unauthenticated' do
      post "/api/v1/investments/#{stock_investment.id}/liquidate"

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
