require 'rails_helper'

RSpec.describe Transactions::BuildParcels, type: :service do
  describe '.call' do
    let(:account) { create(:account) }
    let(:params) do
      {
        title: 'Test Transaction',
        category: nil,
        account: account.name,
        type: 'Transaction::Expense',
        amount: '120.00',
        parcels: '3',
        date: '2024-10-01',
        group: 'Test Group',
        recurrence: 0,
        kind: 1
      }
    end

    let(:expected_transactions) do
      [
        {
          title: 'Test Transaction - Parcela 1/3',
          category_id: nil,
          account_id: account.id,
          type: 'Transaction::Expense',
          amount: 40.0,
          date: '2024-10-01',
          group: 'Test Group',
          recurrence: 0,
          kind: 1
        },
        {
          title: 'Test Transaction - Parcela 2/3',
          category_id: nil,
          account_id: account.id,
          type: 'Transaction::Expense',
          amount: 40.0,
          date: '2024-11-01',
          group: 'Test Group',
          recurrence: 0,
          kind: 1
        },
        {
          title: 'Test Transaction - Parcela 3/3',
          account_id: account.id,
          category_id: nil,
          type: 'Transaction::Expense',
          amount: 40.0,
          date: '2024-12-01',
          group: 'Test Group',
          recurrence: 0,
          kind: 1
        }
      ]
    end

    it 'builds the correct transaction parcels' do
      result = described_class.call(params)
      expect(result.size).to eq(expected_transactions.size)
result.zip(expected_transactions).each do |actual, expected|
  expect(actual).to eq(expected)
end
    end

    context 'when account_id and category_id are provided' do
      let(:category) { create(:category) }
      let(:params) do
        {
          title: 'Test Transaction',
          category_id: category.id,
          account_id: account.id,
          type: 1,
          amount: '50.00',
          parcels: '1',
          date: '2024-10-02',
          group: 'custos_fixos',
          recurrence: 0,
          kind: 1
        }
      end

      it 'uses the ids directly without resolving by name' do
        allow(AccountRepository).to receive(:find_by)
        allow(CategoryRepository).to receive(:find_by)

        result = described_class.call(params)

        expect(AccountRepository).not_to have_received(:find_by)
        expect(CategoryRepository).not_to have_received(:find_by)

        expect(result.first).to include(
          account_id: account.id,
          category_id: category.id,
          type: 'Transaction::Expense'
        )
      end
    end
  end
end
