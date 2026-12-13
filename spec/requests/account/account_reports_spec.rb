require 'rails_helper'

RSpec.describe 'Account::AccountReportsController', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let(:account) { create(:account, user: user) }

  describe 'GET #account_reports' do
    before do
      # `reference` é única por conta, então cada relatório precisa estar em um
      # mês distinto dentro do período consultado.
      create(:account_report, account: account, date: Date.parse('2023-02-02'), reference: '0223')
      create(:account_report, account: account, date: Date.parse('2023-05-10'), reference: '0523')
      create(:account_report, account: account, date: Date.parse('2023-11-20'), reference: '1123')
      create(:account_report, account: account, date: Date.parse('2024-01-02'), reference: '0124')
    end

    it 'returns a list of all account reports in the requested period', :aggregate_failures do
      sign_in user
      get "/api/v1/accounts/#{account.id}/account_reports",
          params: { account_id: account.id, start_date: '2023-01-01', end_date: '2023-12-31' }

      expect(response).to have_http_status(:success)

      expect(response).to be_successful

      parsed_response = JSON.parse(response.body)
      expect(parsed_response.count).to eq(3)
    end

    it 'returns the reports in chronological order', :aggregate_failures do
      sign_in user
      get "/api/v1/accounts/#{account.id}/account_reports",
          params: { start_date: '2023-01-01', end_date: '2023-12-31' }

      parsed_response = JSON.parse(response.body)
      # `reference` é uma coluna integer (ex.: 223 = 02/2023).
      expect(parsed_response.map { |report| report['attributes']['reference'] }).to eq([223, 523, 1123])
    end

    it 'does not return reports from another account' do
      other_account = create(:account, user: user)
      create(:account_report, account: other_account, date: Date.parse('2023-07-07'), reference: '0723')

      sign_in user
      get "/api/v1/accounts/#{account.id}/account_reports",
          params: { start_date: '2023-01-01', end_date: '2023-12-31' }

      parsed_response = JSON.parse(response.body)
      expect(parsed_response.count).to eq(3)
    end

    it 'returns not found when the account belongs to another user' do
      sign_in other_user
      get "/api/v1/accounts/#{account.id}/account_reports"

      expect(response).to have_http_status(:not_found)
    end

    it 'returns unauthorized when not authenticated' do
      get "/api/v1/accounts/#{account.id}/account_reports"

      expect(response).to have_http_status(:unauthorized)
    end
  end

  describe 'GET #current_account_report' do
    let!(:current_month_report) { create(:account_report, date: Date.current, account: account) }
    let!(:old_report) do
      create(:account_report, date: Date.current - 1.month, account: account,
                              reference: (Date.current - 1.month).strftime('%m%y'))
    end

    it 'returns account report from the current month', :aggregate_failures do
      sign_in user
      get "/api/v1/accounts/#{account.id}/current_account_report"

      expect(response).to be_successful

      parsed_response = JSON.parse(response.body)

      expect(parsed_response['id']).to eq(current_month_report.id.to_s)
      expect(parsed_response['id']).not_to eq(old_report.id.to_s)
    end

    it 'creates a zeroed report when the account has none for the current month', :aggregate_failures do
      account_without_report = create(:account, user: user)

      sign_in user
      get "/api/v1/accounts/#{account_without_report.id}/current_account_report"

      expect(response).to be_successful

      parsed_response = JSON.parse(response.body)
      expect(parsed_response['attributes']['month_income'].to_f).to eq(0.0)
      expect(account_without_report.account_reports.count).to eq(1)
    end

    it 'returns not found when the account belongs to another user' do
      sign_in other_user
      get "/api/v1/accounts/#{account.id}/current_account_report"

      expect(response).to have_http_status(:not_found)
    end
  end

  describe 'GET #account_report' do
    let!(:old_report) do
      create(:account_report, date: Date.parse('2023-01-09'), account: account, reference: '0123')
    end
    let!(:report) do
      create(:account_report, date: Date.parse('2023-09-22'), account: account, reference: '0923')
    end

    it 'return account report in the requested period', :aggregate_failures do
      sign_in user
      get "/api/v1/accounts/#{account.id}/account_report",
          params: { account_id: account.id, start_date: '2023-09-01' }

      expect(response).to have_http_status(:success)

      expect(response).to be_successful

      parsed_response = JSON.parse(response.body)

      expect(parsed_response['id']).to eq(report.id.to_s)
      expect(parsed_response['id']).not_to eq(old_report.id.to_s)
    end

    it 'returns not found when there is no report for the requested month' do
      sign_in user
      get "/api/v1/accounts/#{account.id}/account_report", params: { start_date: '2022-03-01' }

      expect(response).to have_http_status(:not_found)
    end
  end
end
