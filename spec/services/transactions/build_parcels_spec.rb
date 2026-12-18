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

    context 'when category name is provided' do
      let(:category_params) do
        {
          title: 'Recebimento',
          category: 'Salário',
          account_id: account.id,
          type: 0,
          amount: '100.00',
          parcels: '1',
          date: '2025-01-05',
          group: nil,
          recurrence: 0,
          kind: 0
        }
      end

      it 'resolves the category by name for the account owner, ignoring accents and case' do
        category = create(:category, user: account.user, name: 'Salario')

        result = described_class.call(category_params)

        expect(result.first[:category_id]).to eq(category.id)
        expect(category.reload.kind).to eq('salary')
      end

      it 'creates the category for the account owner when it does not exist' do
        result = described_class.call(category_params.merge(category: 'Mercado'))

        created = Category.find(result.first[:category_id])
        expect(created).to have_attributes(user_id: account.user_id, name: 'Mercado', kind: nil)
      end

      it 'does not reuse a category from another user' do
        other_category = create(:category, user: create(:user), name: 'Mercado')

        result = described_class.call(category_params.merge(category: 'Mercado'))

        expect(result.first[:category_id]).not_to eq(other_category.id)
        expect(Category.find(result.first[:category_id]).user_id).to eq(account.user_id)
      end

      it 'fills the kind when the name is a special synonym' do
        result = described_class.call(category_params.merge(category: 'Proventos'))

        expect(Category.find(result.first[:category_id]))
          .to have_attributes(user_id: account.user_id, kind: 'earning')
      end

      it 'keeps category_id nil when the category name is blank' do
        result = described_class.call(category_params.merge(category: ''))

        expect(result.first[:category_id]).to be_nil
      end
    end
  end
end
