require 'rails_helper'

RSpec.describe Dividends::Create do
  subject(:create_dividend) { described_class.call(params) }

  let(:investment) { create(:investment, account: account) }
  let(:account) { create(:account) }

  context 'when date is present' do
    let(:params) do
      {
        date: Date.current.strftime('%d/%m/%Y'),
        amount: '10.01',
        investment_id: investment.id,
        shares: 1
      }
    end

    it 'create new dividend', :aggregate_failures do
      response = create_dividend

      expect(response).to be_a(Investments::Dividend)
      expect(response.date).to eq(Date.current)
      expect(response.amount).to eq(10.01)
      expect(response.investment_id).to eq(investment.id)
      expect(response).to be_persisted
    end

    it 'create income transaction' do
      expect { create_dividend }.to change(Transaction::Income, :count).by(1)
    end

    it 'assigns the earning category of the investment owner to the income transaction' do
      create_dividend

      expect(Transaction::Income.last.category).to have_attributes(user_id: account.user_id, kind: 'earning')
    end

    it 'adopts an existing legacy category of the user as earning', :aggregate_failures do
      legacy = create(:category, user: account.user, name: 'Rendimentos')

      expect { create_dividend }.not_to change(Category, :count)

      expect(Transaction::Income.last.category_id).to eq(legacy.id)
      expect(legacy.reload.kind).to eq('earning')
    end
  end

  context 'when date is not present' do
    let(:params) do
      {
        date: '',
        amount: '10.01',
        investment_id: investment.id,
        shares: 1
      }
    end

    it 'create a new investment', :aggregate_failures do
      response = create_dividend

      expect(response).to be_a(Investments::Dividend)
      expect(response.date).to eq(Date.current)
      expect(response.amount).to eq(10.01)
      expect(response.investment_id).to eq(investment.id)
      expect(response).to be_persisted
    end

    it 'create income transaction' do
      expect { create_dividend }.to change(Transaction::Income, :count).by(1)
    end
  end
end
