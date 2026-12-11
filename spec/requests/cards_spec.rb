require 'rails_helper'

RSpec.describe 'Cards', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }

  describe 'GET /api/v1/cards' do
    let!(:card) { create(:account, :card, user: user) }
    let!(:savings_account) { create(:account, user: user) }
    let!(:other_card) { create(:account, :card, user: other_user) }

    it 'returns only the card accounts of the current user', :aggregate_failures do
      sign_in user
      get '/api/v1/cards'

      expect(response).to have_http_status(:ok)
      parsed_response = JSON.parse(response.body)
      expect(parsed_response.map { |c| c['id'] }).to eq([card.id.to_s])
      expect(parsed_response[0]['type']).to eq('card')
      expect(parsed_response[0]['attributes']['name']).to eq(card.name)
      expect(parsed_response[0]['attributes']['account_type']).to eq('Account::Card')
      expect(parsed_response[0]['attributes']).not_to have_key('expenses_by_category')
      expect(parsed_response.map { |c| c['id'] }).not_to include(other_card.id.to_s, savings_account.id.to_s)
    end

    it 'returns 401 when not authenticated' do
      get '/api/v1/cards'

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'GET /api/v1/cards/:id' do
    let(:category) { create(:category, name: 'Food') }
    let(:other_category) { create(:category, name: 'Transport') }
    let!(:card) { create(:account, :card, user: user, name: 'Credit Card', balance: 150) }

    before do
      create(:expense, account: card, category_id: category.id, amount: 100, date: Date.current)
      create(:expense, account: card, category_id: category.id, amount: 50, date: Date.current)
      create(:expense, account: card, category_id: other_category.id, amount: 30, date: Date.current - 1.month)
    end

    it 'returns the card with the current month expenses by category', :aggregate_failures do
      sign_in user
      get "/api/v1/cards/#{card.id}"

      expect(response).to have_http_status(:ok)
      parsed_response = JSON.parse(response.body)
      expect(parsed_response['id']).to eq(card.id.to_s)
      expect(parsed_response['type']).to eq('card')
      expect(parsed_response['attributes']['name']).to eq('Credit Card')
      expect(parsed_response['attributes']['balance']).to eq('150.00')
      expect(parsed_response['attributes']['expenses_by_category']).to eq({ 'Food' => '150.00' })
    end

    it 'returns an empty hash when the card has no expenses in the current month', :aggregate_failures do
      Transaction::Expense.where(account_id: card.id).destroy_all

      sign_in user
      get "/api/v1/cards/#{card.id}"

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)['attributes']['expenses_by_category']).to eq({})
    end

    it 'returns 404 when the card belongs to another user', :aggregate_failures do
      other_card = create(:account, :card, user: other_user)

      sign_in user
      get "/api/v1/cards/#{other_card.id}"

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Not Found' })
    end

    it 'returns 404 when the account is not a card' do
      savings_account = create(:account, user: user)

      sign_in user
      get "/api/v1/cards/#{savings_account.id}"

      expect(response).to have_http_status(:not_found)
    end

    it 'returns 401 when not authenticated' do
      get "/api/v1/cards/#{card.id}"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/cards' do
    context 'with valid attributes' do
      it 'creates a card', :aggregate_failures do
        sign_in user

        expect do
          post '/api/v1/cards', params: { card: { name: 'My Card' } }
        end.to change(Account::Card, :count).by(1)

        expect(response).to have_http_status(:created)
        parsed_response = JSON.parse(response.body)
        expect(parsed_response['type']).to eq('card')
        expect(parsed_response['attributes']['name']).to eq('My Card')
        expect(parsed_response['attributes']['account_type']).to eq('Account::Card')
        expect(parsed_response['attributes']['balance']).to eq('0.00')
        expect(Account::Card.find(parsed_response['id']).user_id).to eq(user.id)
      end

      it 'creates the initial account report of the card', :aggregate_failures do
        sign_in user
        post '/api/v1/cards', params: { card: { name: 'My Card' } }

        card = Account::Card.find(JSON.parse(response.body)['id'])
        expect(card.account_reports.map(&:reference)).to include(Date.current.strftime('%m%y').to_i)
      end

      it 'forces the type as Account::Card', :aggregate_failures do
        sign_in user
        post '/api/v1/cards', params: { card: { name: 'My Card', type: 'Account::Savings' } }

        expect(response).to have_http_status(:created)
        expect(Account::Card.find(JSON.parse(response.body)['id']).type).to eq('Account::Card')
      end
    end

    context 'with invalid attributes' do
      it 'returns 422 when the name is blank', :aggregate_failures do
        sign_in user
        post '/api/v1/cards', params: { card: { name: '' } }

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)).to eq({ 'name' => ["can't be blank"] })
      end

      it 'returns 422 when the name is already taken', :aggregate_failures do
        create(:account, :card, user: user, name: 'My Card')

        sign_in user
        post '/api/v1/cards', params: { card: { name: 'My Card' } }

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)['name']).to eq(['já está em uso'])
        expect(Account::Card.where(user_id: user.id, name: 'My Card').count).to eq(1)
      end
    end

    it 'returns 401 when not authenticated' do
      post '/api/v1/cards', params: { card: { name: 'My Card' } }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'PATCH /api/v1/cards/:id' do
    let!(:card) { create(:account, :card, user: user, name: 'Default') }

    it 'updates the card', :aggregate_failures do
      sign_in user
      patch "/api/v1/cards/#{card.id}", params: { card: { name: 'New Name' } }

      expect(response).to have_http_status(:ok)
      parsed_response = JSON.parse(response.body)
      expect(parsed_response['attributes']['name']).to eq('New Name')
      expect(parsed_response['attributes']['account_type']).to eq('Account::Card')
      expect(card.reload.name).to eq('New Name')
    end

    it 'returns 422 when the name is invalid', :aggregate_failures do
      sign_in user
      patch "/api/v1/cards/#{card.id}", params: { card: { name: '' } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to eq({ 'name' => ["can't be blank"] })
    end

    it 'returns 404 when the card belongs to another user', :aggregate_failures do
      other_card = create(:account, :card, user: other_user, name: 'Other')

      sign_in user
      patch "/api/v1/cards/#{other_card.id}", params: { card: { name: 'Hacked' } }

      expect(response).to have_http_status(:not_found)
      expect(other_card.reload.name).to eq('Other')
    end

    it 'returns 401 when not authenticated' do
      patch "/api/v1/cards/#{card.id}", params: { card: { name: 'New Name' } }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'DELETE /api/v1/cards/:id' do
    let!(:card) { create(:account, :card, user: user) }

    it 'deletes the card', :aggregate_failures do
      sign_in user

      expect do
        delete "/api/v1/cards/#{card.id}"
      end.to change(Account::Account, :count).by(-1)

      expect(response).to have_http_status(:no_content)
    end

    it 'returns 404 when the card belongs to another user', :aggregate_failures do
      other_card = create(:account, :card, user: other_user)

      sign_in user
      delete "/api/v1/cards/#{other_card.id}"

      expect(response).to have_http_status(:not_found)
      expect(Account::Card.find_by(id: other_card.id)).to be_present
    end

    it 'returns 401 when not authenticated' do
      delete "/api/v1/cards/#{card.id}"

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
