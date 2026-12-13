require 'rails_helper'

RSpec.describe 'HomeController', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:account) { create(:account, user: user) }
  let(:other_account) { create(:account, user: other_user) }
  let(:category) { create(:category, user: user) }
  let(:reference_date) { Date.current }

  describe 'GET /api/v1/home' do
    context 'when authenticated' do
      it 'returns the current user and the current period', :aggregate_failures do
        sign_in user
        get '/api/v1/home'

        expect(response).to have_http_status(:ok)

        parsed_response = JSON.parse(response.body)
        expect(parsed_response.dig('user', 'id')).to eq(user.id)
        expect(parsed_response.dig('user', 'email')).to eq(user.email)
        expect(parsed_response.dig('current_period', 'month')).to eq(reference_date.month)
        expect(parsed_response.dig('current_period', 'year')).to eq(reference_date.year)
        expect(parsed_response.dig('current_period', 'label')).to eq(reference_date.strftime('%m/%y'))
      end
    end

    context 'when not authenticated' do
      it 'returns unauthorized' do
        get '/api/v1/home'

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /api/v1/summary' do
    before do
      create(
        :account_report,
        account: account,
        reference: Time.zone.now.strftime('%m%y').to_i,
        month_income: 900.0,
        month_expense: 150.0,
        month_invested: 0.0
      )
      create(:expense, account: account, category_id: category.id, amount: 150.0, group: :custos_fixos)
      create(:income, account: account, category_id: category.id, amount: 900.0, group: :metas)
      create(:expense, account: other_account, amount: 300.0, group: :prazeres)
    end

    context 'when authenticated' do
      it 'returns the dashboard payload', :aggregate_failures do
        sign_in user
        get '/api/v1/summary'

        expect(response).to have_http_status(:ok)

        parsed_response = JSON.parse(response.body)
        expect(parsed_response.keys).to include(
          'user_report', 'past_reports', 'past_reports_chart_data', 'accounts', 'cards',
          'expense_by_category', 'incomes_by_category', 'expenses_by_group',
          'expenses_summary', 'expenses_by_group_detail',
          'ideal_expenses_data', 'investments_by_bucket', 'investments_allocation_percentual'
        )
        expect(parsed_response['user_report']).to include(
          'reference' => reference_date.strftime('%m/%y'),
          'incomes' => '900.00',
          'expenses' => '150.00'
        )
        expect(parsed_response['accounts'].length).to eq(1)
        expect(parsed_response['expense_by_category']['account_expenses'].values).to eq(['150.00'])
        expect(parsed_response['expenses_by_group']).to eq(
          'Metas' => '0.00',
          'Conhecimento' => '0.00',
          'Liberdade Financeira' => '0.00',
          'Custos Fixos' => '150.00',
          'Conforto' => '0.00',
          'Prazeres' => '0.00',
          'Total' => '150.00'
        )
        expect(parsed_response['expenses_summary']).to eq(
          'debit' => '150.00',
          'card' => '0.00',
          'total' => '150.00',
          'invested' => '0.00',
          'groups_total' => '150.00'
        )
        expect(parsed_response.dig('expenses_by_group_detail', 'Total')).to eq(
          'debit' => '150.00',
          'card' => '0.00',
          'invested' => '0.00',
          'total' => '150.00'
        )
        expect(parsed_response.dig('expenses_summary', 'debit'))
          .to eq(parsed_response.dig('user_report', 'expenses'))
        expect(parsed_response.dig('expenses_summary', 'groups_total'))
          .to eq(parsed_response.dig('expenses_by_group', 'Total'))
      end
    end

    context 'when not authenticated' do
      it 'returns unauthorized' do
        get '/api/v1/summary'

        expect(response).to have_http_status(:unauthorized)
      end
    end

    context 'when the user has card expenses and investments' do
      let(:broker_account) { create(:account, :broker, user: user) }
      let(:card_account) { create(:account, :card, user: user) }
      let(:report_reference) { Time.zone.now.strftime('%m%y').to_i }

      before do
        broker_report = create(
          :account_report,
          account: broker_account,
          reference: report_reference,
          month_income: 0.0,
          month_expense: 0.0,
          month_invested: 300.0,
          month_earnings: 0.0,
          month_balance: 0.0
        )
        card_report = create(
          :account_report,
          account: card_account,
          reference: report_reference,
          month_income: 0.0,
          month_expense: 1000.0,
          month_invested: 0.0,
          month_earnings: 0.0,
          month_balance: -1000.0
        )

        create(:expense, account: card_account, account_report: card_report,
                         category_id: category.id, amount: 1000.0, group: :prazeres)
        create(:transaction_investment, account: broker_account, account_report: broker_report,
                                        amount: 300.0, group: :metas)
      end

      it 'composes card expenses and investments', :aggregate_failures do
        sign_in user
        get '/api/v1/summary'

        expect(response).to have_http_status(:ok)

        parsed_response = JSON.parse(response.body)
        expect(parsed_response['expenses_by_group']).to include(
          'Metas' => '300.00',
          'Custos Fixos' => '150.00',
          'Prazeres' => '1000.00',
          'Total' => '1450.00'
        )
        expect(parsed_response['expenses_summary']).to eq(
          'debit' => '150.00',
          'card' => '1000.00',
          'total' => '1150.00',
          'invested' => '300.00',
          'groups_total' => '1450.00'
        )
        expect(parsed_response.dig('expenses_by_group_detail', 'Total')).to eq(
          'debit' => '150.00',
          'card' => '1000.00',
          'invested' => '300.00',
          'total' => '1450.00'
        )
        expect(parsed_response.dig('expenses_summary', 'debit'))
          .to eq(parsed_response.dig('user_report', 'expenses'))
        expect(parsed_response.dig('expenses_summary', 'card'))
          .to eq(parsed_response.dig('user_report', 'card_expenses'))
        expect(parsed_response.dig('expenses_summary', 'invested'))
          .to eq(parsed_response.dig('user_report', 'invested'))
        expect(parsed_response.dig('expenses_summary', 'total')).to eq('1150.00')
      end
    end
  end

  describe 'GET /api/v1/summary for a user without movements' do
    before { create(:account, user: user) }

    it 'returns zeroed expense composition', :aggregate_failures do
      sign_in user
      get '/api/v1/summary'

      expect(response).to have_http_status(:ok)

      parsed_response = JSON.parse(response.body)
      expect(parsed_response['expenses_by_group']).to eq(
        'Metas' => '0.00',
        'Conhecimento' => '0.00',
        'Liberdade Financeira' => '0.00',
        'Custos Fixos' => '0.00',
        'Conforto' => '0.00',
        'Prazeres' => '0.00',
        'Total' => '0.00'
      )
      expect(parsed_response['expenses_summary']).to eq(
        'debit' => '0.00',
        'card' => '0.00',
        'total' => '0.00',
        'invested' => '0.00',
        'groups_total' => '0.00'
      )
      expect(parsed_response.dig('expenses_by_group_detail', 'Total')).to eq(
        'debit' => '0.00',
        'card' => '0.00',
        'invested' => '0.00',
        'total' => '0.00'
      )
    end
  end

  describe 'GET /api/v1/past_summary' do
    let(:period_params) { { month: reference_date.month, year: reference_date.year } }
    let!(:user_report) do
      create(
        :user_report,
        user: user,
        reference: reference_date.strftime('%m/%y'),
        incomes: 1000.0,
        expenses: 400.0,
        card_expenses: 100.0,
        investments: 2000.0
      )
    end

    before do
      create(:expense, account: account, category_id: category.id, amount: 400.0, group: :custos_fixos)
      create(:transaction_investment, account: account, amount: 200.0, group: :metas)
      create(:expense, account: other_account, amount: 999.0, group: :prazeres)
    end

    context 'when authenticated' do
      it 'returns the monthly breakdown for the requested period', :aggregate_failures do
        sign_in user
        get '/api/v1/past_summary', params: period_params

        expect(response).to have_http_status(:ok)

        parsed_response = JSON.parse(response.body)
        expect(parsed_response['summary']).to include(
          'id' => user_report.id,
          'incomes' => '1000.00',
          'expenses' => '400.00',
          'investments' => '2000.00'
        )
        expect(parsed_response['category_data'].first).to include(
          'name' => category.name, 'total' => '400.00', 'percentage' => '100.00'
        )
        expect(parsed_response['group_data'].first).to include(
          'name' => 'Custos Fixos', 'total' => '400.00', 'percentage' => '66.67'
        )
        expect(parsed_response['group_data'].second).to include(
          'name' => 'Metas', 'total' => '200.00', 'percentage' => '33.33'
        )
        expect(parsed_response.dig('charts', 'categories')).to eq(category.name => '400.00')
        expect(parsed_response.dig('charts', 'groups')).to eq(
          'Custos Fixos' => '400.00', 'Metas' => '200.00'
        )
        expect(parsed_response['expenses_variation']).to be_nil
      end

      it 'returns unprocessable entity for an invalid month', :aggregate_failures do
        sign_in user
        get '/api/v1/past_summary', params: { month: 13, year: reference_date.year }

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)).to eq('error' => 'Período inválido')
      end

      it 'returns unprocessable entity for an invalid year', :aggregate_failures do
        sign_in user
        get '/api/v1/past_summary', params: { month: 1, year: 'abc' }

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)).to eq('error' => 'Período inválido')
      end
    end

    context 'when not authenticated' do
      it 'returns unauthorized' do
        get '/api/v1/past_summary', params: period_params

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /api/v1/transactions' do
    let!(:fixed_expense) do
      create(:expense, account: account, category_id: category.id, amount: 100.0, group: :custos_fixos)
    end
    let!(:income) { create(:income, account: account, category_id: category.id, amount: 500.0, group: :metas) }

    before do
      create(:expense, account: other_account, amount: 200.0, group: :prazeres)
    end

    context 'when authenticated' do
      it 'returns only the current user transactions', :aggregate_failures do
        sign_in user
        get '/api/v1/transactions'

        expect(response).to have_http_status(:ok)

        parsed_response = JSON.parse(response.body)
        expect(parsed_response.map { |transaction| transaction['id'].to_i })
          .to contain_exactly(fixed_expense.id, income.id)
        expect(parsed_response.first['attributes'].keys).to include('title', 'amount', 'type', 'date', 'group')
      end

      it 'filters by group', :aggregate_failures do
        sign_in user
        get '/api/v1/transactions', params: { groups: ['custos_fixos'] }

        expect(response).to have_http_status(:ok)

        parsed_response = JSON.parse(response.body)
        expect(parsed_response.map { |transaction| transaction['id'].to_i }).to contain_exactly(fixed_expense.id)
      end

      it 'filters by category', :aggregate_failures do
        sign_in user
        get '/api/v1/transactions', params: { categories: [category.id] }

        expect(response).to have_http_status(:ok)

        parsed_response = JSON.parse(response.body)
        expect(parsed_response.map { |transaction| transaction['id'].to_i })
          .to contain_exactly(fixed_expense.id, income.id)
      end
    end

    context 'when not authenticated' do
      it 'returns unauthorized' do
        get '/api/v1/transactions'

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end

  describe 'GET /api/v1/download_month_report' do
    let(:pdf_content) { '%PDF-1.4 fake pdf content' }
    let(:grover) { instance_double(Grover, to_pdf: pdf_content) }
    let(:period_params) { { month: reference_date.month, year: reference_date.year } }

    before do
      create(:expense, account: account, category_id: category.id, amount: 250.0, group: :custos_fixos)
      create(:income, account: account, category_id: category.id, amount: 1200.0)
      allow(Grover).to receive(:new).and_return(grover)
    end

    context 'when authenticated' do
      it 'returns the monthly report as a pdf attachment', :aggregate_failures do
        sign_in user
        get '/api/v1/download_month_report', params: period_params

        expect(response).to have_http_status(:ok)
        expect(response.media_type).to eq('application/pdf')
        expect(response.headers['Content-Disposition']).to include('attachment')
        expect(response.headers['Content-Disposition']).to include('Resumo_')
        expect(response.body).to eq(pdf_content)
        expect(Grover).to have_received(:new).with(include('Relatório e Projeção Financeira'), anything)
      end

      it 'returns unprocessable entity for an invalid period', :aggregate_failures do
        sign_in user
        get '/api/v1/download_month_report', params: { month: 13, year: reference_date.year }

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)).to eq('error' => 'Período inválido')
        expect(Grover).not_to have_received(:new)
      end
    end

    context 'when not authenticated' do
      it 'returns unauthorized' do
        get '/api/v1/download_month_report', params: period_params

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
