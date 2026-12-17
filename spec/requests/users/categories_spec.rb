require 'rails_helper'

RSpec.describe 'Users::CategoriesController', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }

  describe 'GET #index' do
    let!(:category) { create(:category, user: user) }

    it 'returns a list of categories', :aggregate_failures do
      sign_in user
      get '/api/v1/categories'

      expect(response).to be_successful

      parsed_response = JSON.parse(response.body)
      expect(parsed_response.size).to eq(1)
      expect(parsed_response[0]['id']).to eq(category.id.to_s)
      expect(parsed_response[0]['attributes']['name']).to eq(category.name)
      expect(parsed_response[0]['attributes']['kind']).to be_nil
    end

    it 'returns the special kind when present', :aggregate_failures do
      salary = create(:category, user: user, name: 'Salário', kind: 'salary')

      sign_in user
      get '/api/v1/categories'

      expect(response).to be_successful

      attributes = JSON.parse(response.body).find { |c| c['id'] == salary.id.to_s }['attributes']
      expect(attributes['kind']).to eq('salary')
    end

    it 'does not return categories from another user', :aggregate_failures do
      create(:category, user: other_user)

      sign_in user
      get '/api/v1/categories'

      expect(response).to be_successful
      expect(JSON.parse(response.body).map { |c| c['id'] }).to eq([category.id.to_s])
    end

    it 'returns 401 when not authenticated' do
      get '/api/v1/categories'

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'GET #show' do
    let!(:category) { create(:category, user: user, kind: 'cashback') }

    it 'returns category', :aggregate_failures do
      sign_in user
      get "/api/v1/categories/#{category.id}"

      expect(response).to be_successful

      parsed_response = JSON.parse(response.body)
      expect(parsed_response['id']).to eq(category.id.to_s)
      expect(parsed_response['attributes']['name']).to eq(category.name)
      expect(parsed_response['attributes']['kind']).to eq('cashback')
    end

    it 'returns 404 when category belongs to another user', :aggregate_failures do
      other_category = create(:category, user: other_user)

      sign_in user
      get "/api/v1/categories/#{other_category.id}"

      expect(response).to have_http_status(:not_found)
      expect(JSON.parse(response.body)['error']).to eq('Not Found')
    end

    it 'returns 401 when not authenticated' do
      get "/api/v1/categories/#{category.id}"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST #create' do
    context 'with valid attributes' do
      let(:category_attributes) { attributes_for(:category, user: user) }

      it 'create category', :aggregate_failures do
        sign_in user
        post '/api/v1/categories', params: { category: { name: category_attributes[:name] } }

        expect(response).to be_successful
        expect(Category.count).to eq(1)

        parsed_response = JSON.parse(response.body)
        expect(parsed_response['attributes']['name']).to eq(category_attributes[:name])
        expect(parsed_response['attributes']['kind']).to be_nil
      end

      it 'creates a category with a special kind', :aggregate_failures do
        sign_in user
        post '/api/v1/categories', params: { category: { name: 'Proventos', kind: 'earning' } }

        expect(response).to have_http_status(:created)
        expect(Category.last.kind).to eq('earning')

        parsed_response = JSON.parse(response.body)
        expect(parsed_response['attributes']['kind']).to eq('earning')
      end

      it 'treats a blank kind as no kind', :aggregate_failures do
        sign_in user
        post '/api/v1/categories', params: { category: { name: 'Lazer', kind: '' } }

        expect(response).to have_http_status(:created)
        expect(Category.last.kind).to be_nil
        expect(JSON.parse(response.body)['attributes']['kind']).to be_nil
      end

      it 'allows the same kind for another user', :aggregate_failures do
        create(:category, user: other_user, name: 'Salário', kind: 'salary')

        sign_in user
        post '/api/v1/categories', params: { category: { name: 'Salário', kind: 'salary' } }

        expect(response).to have_http_status(:created)
        expect(Category.where(kind: 'salary').count).to eq(2)
      end
    end

    context 'with invalid attributes' do
      it 'does not create category', :aggregate_failures do
        sign_in user
        post '/api/v1/categories', params: { category: { name: '' } }

        expect(response).to be_unprocessable
        expect(Category.count).to eq(0)

        parsed_response = JSON.parse(response.body)
        expect(parsed_response['error']).to eq('Nome não pode ficar em branco')
      end

      it 'does not create category with an unknown kind', :aggregate_failures do
        sign_in user
        post '/api/v1/categories', params: { category: { name: 'Lazer', kind: 'other' } }

        expect(response).to be_unprocessable
        expect(Category.count).to eq(0)
        expect(JSON.parse(response.body)['error']).to eq('Tipo não está incluído na lista')
      end

      it 'does not create a second category with the same kind for the user', :aggregate_failures do
        create(:category, user: user, name: 'Salário', kind: 'salary')

        sign_in user
        post '/api/v1/categories', params: { category: { name: 'Outro Salário', kind: 'salary' } }

        expect(response).to be_unprocessable
        expect(Category.where(user: user, kind: 'salary').count).to eq(1)
        expect(JSON.parse(response.body)['error']).to eq('Tipo já está em uso')
      end
    end

    it 'returns 401 when not authenticated' do
      post '/api/v1/categories', params: { category: { name: 'Lazer' } }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'PUT #update' do
    let!(:category) { create(:category, user: user, name: 'Default') }

    context 'with valid attributes' do
      it 'update category', :aggregate_failures do
        sign_in user
        put "/api/v1/categories/#{category.id}", params: { category: { name: 'New Name' } }

        expect(response).to be_successful

        parsed_response = JSON.parse(response.body)
        expect(parsed_response['attributes']['name']).not_to eq(category[:name])
        expect(parsed_response['attributes']['name']).to eq('New Name')
        expect(parsed_response['attributes']['kind']).to be_nil
      end

      it 'updates the special kind', :aggregate_failures do
        sign_in user
        put "/api/v1/categories/#{category.id}", params: { category: { kind: 'earning' } }

        expect(response).to be_successful
        expect(category.reload.kind).to eq('earning')
        expect(JSON.parse(response.body)['attributes']['kind']).to eq('earning')
      end

      it 'clears the special kind when a blank value is sent', :aggregate_failures do
        category.update!(kind: 'earning')

        sign_in user
        put "/api/v1/categories/#{category.id}", params: { category: { kind: '' } }

        expect(response).to be_successful
        expect(category.reload.kind).to be_nil
        expect(JSON.parse(response.body)['attributes']['kind']).to be_nil
      end
    end

    context 'with invalid attributes' do
      it 'does not update category', :aggregate_failures do
        sign_in user
        put "/api/v1/categories/#{category.id}", params: { category: { name: nil } }

        expect(response).to be_unprocessable

        parsed_response = JSON.parse(response.body)
        expect(parsed_response['error']).to eq('Nome não pode ficar em branco')
      end

      it 'does not update category with an unknown kind', :aggregate_failures do
        sign_in user
        put "/api/v1/categories/#{category.id}", params: { category: { kind: 'other' } }

        expect(response).to be_unprocessable
        expect(category.reload.kind).to be_nil
        expect(JSON.parse(response.body)['error']).to eq('Tipo não está incluído na lista')
      end

      it 'does not update category with a kind already used by the user', :aggregate_failures do
        create(:category, user: user, name: 'Salário', kind: 'salary')

        sign_in user
        put "/api/v1/categories/#{category.id}", params: { category: { kind: 'salary' } }

        expect(response).to be_unprocessable
        expect(category.reload.kind).to be_nil
        expect(JSON.parse(response.body)['error']).to eq('Tipo já está em uso')
      end
    end

    it 'returns 401 when not authenticated' do
      put "/api/v1/categories/#{category.id}", params: { category: { name: 'New Name' } }

      expect(response).to have_http_status(:unauthorized)
    end

    it 'returns 404 when category belongs to another user', :aggregate_failures do
      other_category = create(:category, user: other_user)

      sign_in user
      put "/api/v1/categories/#{other_category.id}", params: { category: { name: 'New Name' } }

      expect(response).to have_http_status(:not_found)
      expect(other_category.reload.name).not_to eq('New Name')
    end
  end

  describe 'DELETE #delete' do
    let!(:category) { create(:category, user: user) }

    it 'delete category', :aggregate_failures do
      sign_in user
      delete "/api/v1/categories/#{category.id}"

      expect(response).to be_successful
      expect(Category.count).to eq(0)
    end

    it 'returns 404 when category belongs to another user', :aggregate_failures do
      other_category = create(:category, user: other_user)

      sign_in user
      delete "/api/v1/categories/#{other_category.id}"

      expect(response).to have_http_status(:not_found)
      expect(Category.exists?(other_category.id)).to be(true)
    end

    it 'returns 401 when not authenticated' do
      delete "/api/v1/categories/#{category.id}"

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
