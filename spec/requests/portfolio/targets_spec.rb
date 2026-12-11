require 'rails_helper'

RSpec.describe 'Portfolio::Targets', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:account) { create(:account, user: user) }

  before do
    create(:investment, account: account, kind: 'fixed', invested_amount: 100, current_amount: 100, shares_total: 10)
  end

  describe 'GET /api/v1/portfolio/targets' do
    it 'returns the allocation report with the targets of the current user', :aggregate_failures do
      create(:asset_class_target, user: user, kind: :fixed, target_percentage: 40.0)
      create(:asset_class_target, user: other_user, kind: :stock, target_percentage: 100.0)

      sign_in user
      get '/api/v1/portfolio/targets'

      expect(response).to have_http_status(:ok)

      parsed_response = JSON.parse(response.body)
      attributes = parsed_response['attributes']

      expect(parsed_response['type']).to eq('portfolio_targets')
      expect(parsed_response['id']).to eq(user.id.to_s)
      expect(attributes['user_id']).to eq(user.id)
      expect(attributes['total_patrimony']).to eq('100.00')

      fixed_class = attributes['classes'].find { |asset_class| asset_class['kind'] == 'fixed' }
      expect(fixed_class).to include(
        'total_value' => '100.00',
        'real_percentage' => '100.00',
        'target_percentage' => '40.00',
        'deviation' => '60.00'
      )
      expect(fixed_class['kind_human']).to be_a(String)

      expect(attributes['targets']).to eq([{ 'kind' => 'fixed', 'target_percentage' => '40.00' }])
    end

    it 'returns an empty target list when the user has no targets', :aggregate_failures do
      sign_in user
      get '/api/v1/portfolio/targets'

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)['attributes']['targets']).to eq([])
    end

    it 'returns 401 when unauthenticated' do
      get '/api/v1/portfolio/targets'

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'POST /api/v1/portfolio/targets' do
    it 'creates the targets of the current user', :aggregate_failures do
      sign_in user

      expect do
        post '/api/v1/portfolio/targets', params: { targets: { fixed: '60', stock: '40' } }
      end.to change(AssetClassTarget, :count).by(2)

      expect(response).to have_http_status(:created)

      targets = JSON.parse(response.body)['attributes']['targets']
      expect(targets).to contain_exactly(
        { 'kind' => 'fixed', 'target_percentage' => '60.00' },
        { 'kind' => 'stock', 'target_percentage' => '40.00' }
      )
    end

    it 'returns 422 when the sum is not 100%', :aggregate_failures do
      sign_in user

      expect do
        post '/api/v1/portfolio/targets', params: { targets: { fixed: '70' } }
      end.not_to change(AssetClassTarget, :count)

      expect(response).to have_http_status(:unprocessable_entity)

      error = JSON.parse(response.body)['error']
      expect(error).to include('100%')
    end

    it 'returns 422 when the asset class is invalid', :aggregate_failures do
      sign_in user

      expect do
        post '/api/v1/portfolio/targets', params: { targets: { bitcoin: '100' } }
      end.not_to change(AssetClassTarget, :count)

      expect(response).to have_http_status(:unprocessable_entity)
      expect(JSON.parse(response.body)).to eq({ 'error' => 'Classe de ativo inválida: bitcoin' })
    end

    it 'returns 401 when unauthenticated' do
      post '/api/v1/portfolio/targets', params: { targets: { fixed: '100' } }

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'PUT /api/v1/portfolio/targets' do
    it 'updates the targets of the current user', :aggregate_failures do
      create(:asset_class_target, user: user, kind: :fixed, target_percentage: 100.0)

      sign_in user
      put '/api/v1/portfolio/targets', params: { targets: { fixed: '40', stock: '60' } }

      expect(response).to have_http_status(:ok)
      expect(user.asset_class_targets.find_by(kind: :fixed).target_percentage).to eq(40.0)

      targets = JSON.parse(response.body)['attributes']['targets']
      expect(targets).to contain_exactly(
        { 'kind' => 'fixed', 'target_percentage' => '40.00' },
        { 'kind' => 'stock', 'target_percentage' => '60.00' }
      )
    end

    it 'accepts PATCH', :aggregate_failures do
      sign_in user

      patch '/api/v1/portfolio/targets', params: { targets: { fixed: '100' } }

      expect(response).to have_http_status(:ok)
      expect(JSON.parse(response.body)['attributes']['targets']).to eq(
        [{ 'kind' => 'fixed', 'target_percentage' => '100.00' }]
      )
    end

    it 'returns 422 and keeps the previous targets when the sum is not 100%', :aggregate_failures do
      create(:asset_class_target, user: user, kind: :fixed, target_percentage: 100.0)

      sign_in user
      put '/api/v1/portfolio/targets', params: { targets: { fixed: '90', stock: '20' } }

      expect(response).to have_http_status(:unprocessable_entity)
      expect(user.asset_class_targets.find_by(kind: :fixed).target_percentage).to eq(100.0)
      expect(user.asset_class_targets.count).to eq(1)
    end

    it 'returns 401 when unauthenticated' do
      put '/api/v1/portfolio/targets', params: { targets: { fixed: '100' } }

      expect(response).to have_http_status(:unauthorized)
    end
  end
end
