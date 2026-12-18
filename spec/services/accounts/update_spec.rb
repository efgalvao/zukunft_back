require 'rails_helper'

RSpec.describe Accounts::Update do
  let!(:user) { create(:user) }
  let!(:account) { create(:account, user: user, name: 'Original Account', type: 'Account::Savings') }
  let(:valid_params) do
    {
      id: account.id,
      name: 'Updated Account',
      type: 'Account::Savings',
      user_id: user.id
    }
  end

  describe '.update' do
    subject(:update_account) { described_class.update(params) }

    context 'with valid params' do
      let(:params) { valid_params }

      it 'updates the account successfully', :aggregate_failures do
        result = update_account

        expect(result).to be_a(Account::Savings)
        expect(result).to be_persisted
        expect(result.errors).to be_empty
        expect(result.name).to eq('Updated Account')
        expect(account.reload.name).to eq('Updated Account')
      end
    end

    context 'with invalid params' do
      context 'when id is missing' do
        let(:params) { valid_params.except(:id) }

        it 'returns an invalid account with base error', :aggregate_failures do
          result = update_account

          expect(result).not_to be_persisted
          expect(result.errors[:base]).to include('ID da conta não pode ficar em branco')
        end
      end

      context 'when name is blank' do
        let(:params) { valid_params.merge(name: '') }

        it 'returns the account with name error', :aggregate_failures do
          result = update_account

          expect(result.errors[:name]).to include("can't be blank")
          expect(account.reload.name).to eq('Original Account')
        end
      end

      context 'when type is invalid' do
        let(:params) { valid_params.merge(type: 'InvalidType') }

        it 'returns the account with type error', :aggregate_failures do
          result = update_account

          expect(result.errors[:type]).to include('Tipo de conta inválido')
          expect(account.reload.type).to eq('Account::Savings')
        end
      end
    end

    context 'with unauthorized access' do
      let(:other_user) { create(:user) }
      let(:params) { valid_params.merge(user_id: other_user.id) }

      it 'returns an invalid account with Not Found error', :aggregate_failures do
        result = update_account

        expect(result).not_to be_persisted
        expect(result.errors[:base]).to include('Not Found')
        expect(account.reload.name).to eq('Original Account')
      end
    end

    context 'when account is not found' do
      let(:params) { valid_params.merge(id: 0) }

      it 'returns an invalid account with Not Found error', :aggregate_failures do
        result = update_account

        expect(result).not_to be_persisted
        expect(result.errors[:base]).to include('Not Found')
      end
    end

    context 'when an error occurs' do
      let(:params) { valid_params }

      before do
        allow(ActiveRecord::Base).to receive(:transaction).and_raise(StandardError, 'Test error')
      end

      it 'returns the account with the error message', :aggregate_failures do
        result = update_account

        expect(result.errors[:base]).to include('Test error')
        expect(account.reload.name).to eq('Original Account')
      end
    end
  end
end
