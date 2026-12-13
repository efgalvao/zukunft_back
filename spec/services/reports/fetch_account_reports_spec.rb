require 'rails_helper'

RSpec.describe Reports::FetchAccountReports do
  let(:user) { create(:user) }
  let(:account) { create(:account, user: user) }

  describe '.account_reports' do
    before do
      create(:account_report, account: account, date: Date.new(2023, 2, 2), reference: '0223')
      create(:account_report, account: account, date: Date.new(2023, 8, 15), reference: '0823')
      create(:account_report, account: account, date: Date.new(2024, 1, 2), reference: '0124')
    end

    it 'returns the reports inside the given period in chronological order' do
      response = described_class.account_reports(
        account_id: account.id,
        start_date: '2023-01-01',
        end_date: '2023-12-31'
      )

      expect(response.map { |report| report.date.strftime('%m%y').to_i }).to eq([223, 823])
    end

    it 'ignores reports from other accounts' do
      other_account = create(:account, user: user)
      create(:account_report, account: other_account, date: Date.current,
                              reference: Date.current.strftime('%m%y'))
      create(:account_report, account: account, date: Date.current,
                              reference: Date.current.strftime('%m%y'))

      response = described_class.account_reports(account_id: account.id)

      expect(response.map(&:account_id).uniq).to eq([account.id])
    end

    it 'defaults to the last twelve months' do
      create(:account_report, account: account, date: Date.current, reference: Date.current.strftime('%m%y'))
      create(:account_report, account: account, date: Date.current - 13.months,
                              reference: (Date.current - 13.months).strftime('%m%y'))

      response = described_class.account_reports(account_id: account.id)

      expect(response.map(&:date)).to include(Date.current)
      expect(response.map(&:date)).not_to include(Date.current - 13.months)
    end
  end

  describe '.current_account_report' do
    it 'returns the report of the current month' do
      current_report = create(:account_report, account: account, date: Date.current)
      create(:account_report, account: account, date: Date.current - 1.month,
                              reference: (Date.current - 1.month).strftime('%m%y'))

      expect(described_class.current_account_report(account_id: account.id)).to eq(current_report)
    end

    it 'creates a zeroed report when the current month has none' do
      expect { described_class.current_account_report(account_id: account.id) }
        .to change(Account::AccountReport, :count).by(1)

      report = described_class.current_account_report(account_id: account.id)

      expect(report.month_income.to_f).to eq(0.0)
      expect(report.month_expense.to_f).to eq(0.0)
      expect(report.reference).to eq(Date.current.strftime('%m%y').to_i)
    end

    it 'returns nil when the account does not exist' do
      expect(described_class.current_account_report(account_id: 'invalid')).to be_nil
    end
  end

  describe '.account_report' do
    it 'returns the report of the reference month' do
      report = create(:account_report, account: account, date: Date.new(2023, 9, 22), reference: '0923')

      expect(described_class.account_report(account_id: account.id, reference_date: '2023-09-01'))
        .to eq(report)
    end

    it 'returns nil when the reference month has no report' do
      expect(described_class.account_report(account_id: account.id, reference_date: '2022-03-01'))
        .to be_nil
    end
  end
end
