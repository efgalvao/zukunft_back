require 'rails_helper'

RSpec.describe Categories::Resolve do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }

  describe '.call' do
    it 'creates the default category for the kind when the user has none' do
      category = described_class.call(user_id: user.id, kind: 'earning')

      expect(category).to be_persisted
      expect(category).to have_attributes(user_id: user.id, name: 'Proventos', kind: 'earning')
    end

    it 'returns the existing category of the kind' do
      existing = create(:category, user: user, name: 'Meus proventos', kind: 'earning')

      expect(described_class.call(user_id: user.id, kind: 'earning')).to eq(existing)
    end

    it 'adopts a legacy category matched by normalized name and fills the kind', :aggregate_failures do
      legacy = create(:category, user: user, name: 'Rendimentos')

      category = described_class.call(user_id: user.id, kind: 'earning')

      expect(category).to eq(legacy)
      expect(legacy.reload.kind).to eq('earning')
      expect(user.categories.where(kind: 'earning').count).to eq(1)
    end

    it 'ignores accent differences when adopting', :aggregate_failures do
      legacy = create(:category, user: user, name: 'Salario')

      category = described_class.call(user_id: user.id, kind: 'salary')

      expect(category).to eq(legacy)
      expect(legacy.reload.kind).to eq('salary')
    end

    it 'does not reuse a category of another user' do
      other_category = create(:category, user: other_user, name: 'Proventos', kind: 'earning')

      category = described_class.call(user_id: user.id, kind: 'earning')

      expect(category.user_id).to eq(user.id)
      expect(category.id).not_to eq(other_category.id)
    end

    it 'raises for an unknown kind' do
      expect { described_class.call(user_id: user.id, kind: 'unknown') }
        .to raise_error(ArgumentError, 'Unknown kind: unknown')
    end
  end

  describe '.by_name' do
    it 'returns nil for a blank name' do
      expect(described_class.by_name(user_id: user.id, name: ' ')).to be_nil
    end

    it 'finds an existing category ignoring case and accents' do
      existing = create(:category, user: user, name: 'Alimentacao')

      expect(described_class.by_name(user_id: user.id, name: ' alimentação ')).to eq(existing)
    end

    it 'creates the category for the user when it does not exist' do
      category = described_class.by_name(user_id: user.id, name: 'Mercado')

      expect(category).to have_attributes(user_id: user.id, name: 'Mercado', kind: nil)
    end

    it 'resolves synonyms through the kind and fills it', :aggregate_failures do
      legacy = create(:category, user: user, name: 'Proventos')

      category = described_class.by_name(user_id: user.id, name: 'Proventos')

      expect(category).to eq(legacy)
      expect(legacy.reload.kind).to eq('earning')
    end

    it 'creates the default earning category when the synonym has no existing category' do
      category = described_class.by_name(user_id: user.id, name: 'Juros sobre capital próprio')

      expect(category).to have_attributes(user_id: user.id, name: 'Proventos', kind: 'earning')
    end

    it 'does not reuse a category of another user', :aggregate_failures do
      other_category = create(:category, user: other_user, name: 'Cashback')

      category = described_class.by_name(user_id: user.id, name: 'Cashback')

      expect(category.id).not_to eq(other_category.id)
      expect(category).to have_attributes(user_id: user.id, kind: 'cashback')
    end
  end
end
