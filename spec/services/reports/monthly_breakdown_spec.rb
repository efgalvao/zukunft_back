require 'rails_helper'

RSpec.describe Reports::MonthlyBreakdown do
  let(:user) { create(:user) }
  let(:reference_date) { Date.current }
  let(:account) { create(:account, user: user) }
  let(:broker_account) { create(:account, :broker, user: user) }
  let(:card_account) { create(:account, :card, user: user) }
  let(:other_user) { create(:user) }
  let(:other_account) { create(:account, user: other_user) }
  let(:savings_report) { create(:account_report, account: account) }
  let(:broker_report) { create(:account_report, account: broker_account) }
  let(:card_report) { create(:account_report, account: card_account) }
  let(:other_report) { create(:account_report, account: other_account) }
  let(:category_fixed) { create(:category, user: user) }
  let(:category_leisure) { create(:category, user: user) }
  let(:category_investment) { create(:category, user: user) }

  describe '#call' do
    subject(:breakdown) { described_class.new(user, reference_date.month, reference_date.year).call }

    context 'when there are expenses and investments' do
      before do
        create(:expense, account: account, account_report: savings_report,
                         category_id: category_fixed.id, amount: 100.0, group: :custos_fixos,
                         date: reference_date)
        create(:expense, account: card_account, account_report: card_report,
                         category_id: category_leisure.id, amount: 300.0, group: :prazeres,
                         date: reference_date)
        create(:transaction_investment, account: broker_account, account_report: broker_report,
                                        category_id: category_investment.id, amount: 200.0,
                                        group: :metas, date: reference_date)
        create(:transaction_investment, account: card_account, account_report: card_report,
                                        category_id: category_investment.id, amount: 50.0,
                                        group: :metas, date: reference_date)
        create(:expense, account: other_account, account_report: other_report,
                         amount: 999.0, group: :prazeres, date: reference_date)
      end

      it 'aggregates groups with expenses and investments' do
        expect(breakdown[:group_data]).to eq(
          [
            { name: 'Prazeres', total: 300.0, percentage: 50.0 },
            { name: 'Metas', total: 200.0, percentage: 33.33 },
            { name: 'Custos Fixos', total: 100.0, percentage: 16.67 }
          ]
        )
        expect(breakdown[:charts][:groups]).to eq(
          'Prazeres' => 300.0, 'Metas' => 200.0, 'Custos Fixos' => 100.0
        )
      end

      it 'keeps categories limited to expenses' do
        expect(breakdown[:category_data]).to eq(
          [
            { name: category_leisure.name, total: 300.0, percentage: 75.0 },
            { name: category_fixed.name, total: 100.0, percentage: 25.0 }
          ]
        )
        expect(breakdown[:charts][:categories]).to eq(
          category_leisure.name => 300.0, category_fixed.name => 100.0
        )
        expect(breakdown[:charts][:categories]).not_to have_key(category_investment.name)
      end

      it 'does not include other users transactions' do
        expect(breakdown[:charts][:groups].values.sum).to eq(600.0)
      end
    end

    context 'when there is a legacy expense without group' do
      before do
        # Registro legado sem grupo não passa pela validação de presença.
        # rubocop:disable Rails/SkipsModelValidations
        expense = create(:expense, account: account, account_report: savings_report,
                                   category_id: category_fixed.id, amount: 100.0,
                                   group: :custos_fixos, date: reference_date)
        expense.update_column(:group, nil)
        # rubocop:enable Rails/SkipsModelValidations
      end

      it 'labels the expense as Sem Grupo' do
        expect(breakdown[:group_data]).to eq(
          [{ name: 'Sem Grupo', total: 100.0, percentage: 100.0 }]
        )
        expect(breakdown[:charts][:groups]).to eq('Sem Grupo' => 100.0)
      end
    end

    context 'when there is a legacy investment without group' do
      before do
        create(:transaction_investment, account: broker_account, account_report: broker_report,
                                        category_id: category_investment.id, amount: 200.0,
                                        group: :metas, date: reference_date)
        # Registro legado sem grupo não passa pela validação de presença.
        # rubocop:disable Rails/SkipsModelValidations
        investment = create(:transaction_investment, account: broker_account, account_report: broker_report,
                                                     amount: 50.0, group: :metas, date: reference_date)
        investment.update_column(:group, nil)
        # rubocop:enable Rails/SkipsModelValidations
      end

      it 'keeps the investment out of the group breakdown' do
        expect(breakdown[:group_data]).to eq(
          [{ name: 'Metas', total: 200.0, percentage: 100.0 }]
        )
        expect(breakdown[:charts][:groups]).to eq('Metas' => 200.0)
      end
    end

    context 'when there are no transactions in the period' do
      it 'returns empty breakdowns' do
        expect(breakdown[:category_data]).to eq([])
        expect(breakdown[:group_data]).to eq([])
        expect(breakdown[:charts]).to eq(categories: {}, groups: {})
        expect(breakdown[:summary]).to be_nil
        expect(breakdown[:expenses_variation]).to be_nil
      end
    end
  end
end
