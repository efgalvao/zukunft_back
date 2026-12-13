require 'rails_helper'

RSpec.describe Users::FetchExpensesByGroup do
  let(:user) { create(:user) }
  let(:account) { create(:account, user: user) }
  let(:card_account) { create(:account, :card, user: user) }
  let(:other_user) { create(:user) }
  let(:other_account) { create(:account, user: other_user) }
  let(:other_card_account) { create(:account, :card, user: other_user) }
  let(:expense_one) { create(:expense, group: 'metas', amount: 100, account: account) }
  let(:expense_two) { create(:expense, group: 'metas', amount: 200, account: account) }
  let(:expense_three) { create(:expense, group: 'conforto', amount: 200, account: account) }
  let(:other_user_expense) { create(:expense, group: 'metas', amount: 200, account: other_account) }
  let(:objective) { create(:transaction_investment, group: 2, amount: 300, account: account, kind: 1) }

  describe '#call' do
    subject(:service) { described_class.new(user.id).call }

    context 'when there are expenses in the group' do
      before do
        expense_one
        expense_two
        expense_three
        other_user_expense
        objective
      end

      it 'returns the expenses for the group' do
        expect(service).to eq(
          { Metas: 600.0,
            Conhecimento: 0.0,
            'Liberdade Financeira': 0.0,
            'Custos Fixos': 0.0,
            Conforto: 200.0,
            Prazeres: 0.0,
            Total: 800.0 }
        )
      end

      it 'keeps Total equal to the sum of the six group lines' do
        expect(service[:Total]).to eq(service.except(:Total).values.sum)
      end
    end

    context 'when there are card expenses' do
      before do
        create(:expense, group: 'prazeres', amount: 50, account: card_account)
        create(:expense, group: 'prazeres', amount: 500, account: other_card_account)
      end

      it 'includes only the card expenses of the user' do
        expect(service[:Prazeres]).to eq(50.0)
        expect(service[:Total]).to eq(50.0)
      end
    end

    context 'when there are debit, card and investment entries' do
      before do
        expense_one
        expense_two
        expense_three
        create(:expense, group: 'prazeres', amount: 50, account: card_account)
        objective
        other_user_expense
        create(:expense, group: 'prazeres', amount: 500, account: other_card_account)
      end

      it 'composes every source per group' do
        expect(service).to eq(
          { Metas: 600.0,
            Conhecimento: 0.0,
            'Liberdade Financeira': 0.0,
            'Custos Fixos': 0.0,
            Conforto: 200.0,
            Prazeres: 50.0,
            Total: 850.0 }
        )
      end

      it 'keeps Total equal to the sum of the six group lines' do
        expect(service[:Total]).to eq(service.except(:Total).values.sum)
      end
    end

    context 'when there are expenses and investments in different groups' do
      before do
        create(:expense, group: 'liberdade_financeira', amount: 70, account: account)
        create(:transaction_investment, group: 'liberdade_financeira', amount: 30, account: account)
        create(:transaction_investment, group: 'conhecimento', amount: 40, account: account)
      end

      it 'adds each entry to its own group' do
        expect(service).to include('Liberdade Financeira': 100.0, Conhecimento: 40.0)
        expect(service[:Total]).to eq(140.0)
      end
    end

    context 'when there is an investment on a card account' do
      before { create(:transaction_investment, group: 'metas', amount: 99, account: card_account) }

      it 'does not include card investments' do
        expect(service[:Metas]).to eq(0.0)
        expect(service[:Total]).to eq(0.0)
      end
    end

    context 'when there are legacy entries without group' do
      before do
        # Registros legados sem grupo não passam pela validação de presença.
        # rubocop:disable Rails/SkipsModelValidations
        expense = create(:expense, group: 'metas', amount: 70, account: account)
        expense.update_column(:group, nil)
        card_expense = create(:expense, group: 'prazeres', amount: 30, account: card_account)
        card_expense.update_column(:group, nil)
        investment = create(:transaction_investment, group: 'metas', amount: 50, account: account)
        investment.update_column(:group, nil)
        # rubocop:enable Rails/SkipsModelValidations
      end

      it 'keeps ungrouped entries out of the composition' do
        expect(service[:Total]).to eq(0.0)
        expect(described_class.composition(user.id)[:summary]).to eq(
          debit: 0.0,
          card: 0.0,
          total: 0.0,
          invested: 0.0,
          groups_total: 0.0
        )
      end
    end

    context 'when there are no expenses in the group' do
      it 'returns zeroed groups' do
        expect(service).to eq(
          { Metas: 0.0,
            Conhecimento: 0.0,
            'Liberdade Financeira': 0.0,
            'Custos Fixos': 0.0,
            Conforto: 0.0,
            Prazeres: 0.0,
            Total: 0.0 }
        )
      end
    end
  end

  describe '.composition' do
    subject(:composition) { described_class.composition(user.id) }

    before do
      expense_one
      expense_two
      expense_three
      create(:expense, group: 'prazeres', amount: 50, account: card_account)
      objective
    end

    it 'returns groups, summary and detail' do
      expect(composition.keys).to contain_exactly(:groups, :summary, :detail)
    end

    it 'keeps detail and groups aligned' do
      groups = composition[:groups]
      detail = composition[:detail]

      expect(detail.keys).to eq([:Metas, :Conhecimento, :'Liberdade Financeira', :'Custos Fixos',
                                 :Conforto, :Prazeres, :Total])
      detail.except(:Total).each do |name, values|
        expect(values[:total]).to eq(groups[name])
      end
    end

    it 'opens each group by source' do
      expect(composition[:detail][:Metas]).to eq(
        debit: 300.0,
        card: 0.0,
        invested: 300.0,
        total: 600.0
      )
      expect(composition[:detail][:Conforto]).to eq(
        debit: 200.0,
        card: 0.0,
        invested: 0.0,
        total: 200.0
      )
      expect(composition[:detail][:Prazeres]).to eq(
        debit: 0.0,
        card: 50.0,
        invested: 0.0,
        total: 50.0
      )
      expect(composition[:detail][:'Custos Fixos']).to eq(
        debit: 0.0,
        card: 0.0,
        invested: 0.0,
        total: 0.0
      )
    end

    it 'closes summary with the detail Total' do
      summary = composition[:summary]
      total = composition[:detail][:Total]

      expect(summary).to eq(
        debit: 500.0,
        card: 50.0,
        total: 550.0,
        invested: 300.0,
        groups_total: 850.0
      )
      expect(total).to eq(debit: 500.0, card: 50.0, invested: 300.0, total: 850.0)
      expect(summary[:total]).to eq(summary[:debit] + summary[:card])
      expect(summary[:groups_total]).to eq(composition[:groups][:Total])
    end
  end
end
