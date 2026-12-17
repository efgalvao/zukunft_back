require 'rails_helper'

RSpec.describe InterestOnEquities::Create do
  subject(:create_interest_on_equity) { described_class.call(params) }

  let(:investment) { create(:investment, account: account) }
  let(:account) { create(:account) }

  context 'when date is present' do
    let(:params) do
      {
        date: Date.current.strftime('%d/%m/%Y'),
        amount: '10.01',
        investment_id: investment.id
      }
    end

    it 'creates new interest_on_equity', :aggregate_failures do
      response = create_interest_on_equity

      expect(response).to be_a(Investments::InterestOnEquity)
      expect(response.date).to eq(Date.current)
      expect(response.amount).to eq(10.01)
      expect(response.investment_id).to eq(investment.id)
      expect(response).to be_persisted
    end

    it 'creates income transaction' do
      expect { create_interest_on_equity }.to change(Transaction::Income, :count).by(1)
    end

    it 'assigns the earning category of the investment owner to the income transaction' do
      create_interest_on_equity

      expect(Transaction::Income.last.category).to have_attributes(user_id: account.user_id, kind: 'earning')
    end

    it 'adopts an existing legacy category of the user as earning', :aggregate_failures do
      legacy = create(:category, user: account.user, name: 'Proventos')

      expect { create_interest_on_equity }.not_to change(Category, :count)

      expect(Transaction::Income.last.category_id).to eq(legacy.id)
      expect(legacy.reload.kind).to eq('earning')
    end
  end

  context 'when date is not present' do
    let(:params) do
      {
        date: '',
        amount: '10.01',
        investment_id: investment.id
      }
    end

    it 'creates a new interest_on_equity', :aggregate_failures do
      response = create_interest_on_equity

      expect(response).to be_a(Investments::InterestOnEquity)
      expect(response.date).to eq(Date.current)
      expect(response.amount).to eq(10.01)
      expect(response.investment_id).to eq(investment.id)
      expect(response).to be_persisted
    end

    it 'creates income transaction' do
      expect { create_interest_on_equity }.to change(Transaction::Income, :count).by(1)
    end
  end
end
