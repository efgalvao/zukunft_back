require 'rails_helper'

RSpec.describe Accounts::Create do
  subject(:create_account) { described_class.create(account_params) }

  let!(:user) { create(:user) }
  let(:account_params) do
    {
      name: 'My Account',
      type: 'Account::Savings',
      user_id: user.id
    }
  end

  describe '.create' do
    context 'with valid parameters' do
      it 'creates a new account and initial report', :aggregate_failures do
        result = nil

        expect { result = create_account }
          .to change(Account::Account, :count).by(1)
          .and change(Account::AccountReport, :count).by(1)

        expect(result).to be_a(Account::Savings)
        expect(result).to be_persisted
        expect(result.errors).to be_empty
        expect(result.type).to eq('Account::Savings')
        expect(result.name).to eq('My Account')
        expect(result.user_id).to eq(user.id)
        expect(result.balance).to eq(0)
        expect(result.account_reports).to exist
      end

      context 'when creating a broker account' do
        let(:account_params) do
          {
            name: 'My Broker Account',
            type: 'Account::Broker',
            user_id: user.id
          }
        end

        it 'creates a broker account successfully', :aggregate_failures do
          result = create_account

          expect(result).to be_a(Account::Broker)
          expect(result).to be_persisted
          expect(result.errors).to be_empty
          expect(result.type).to eq('Account::Broker')
        end
      end
    end

    context 'with invalid parameters' do
      context 'when type is invalid' do
        let(:account_params) do
          {
            name: 'My Account',
            type: 'InvalidType',
            user_id: user.id
          }
        end

        it 'returns an invalid account with type error', :aggregate_failures do
          result = nil

          expect { result = create_account }.not_to change(Account::Account, :count)

          expect(result).to be_a(Account::Account)
          expect(result).not_to be_persisted
          expect(result.errors[:type]).to include(
            'Tipo de conta inválido. Tipos permitidos: Account::Savings, Account::Broker, Account::Card'
          )
        end
      end

      context 'when name is missing' do
        let(:account_params) do
          {
            type: 'Account::Savings',
            user_id: user.id
          }
        end

        it 'returns an invalid account with name error', :aggregate_failures do
          result = nil

          expect { result = create_account }.not_to change(Account::Account, :count)

          expect(result).not_to be_persisted
          expect(result.errors[:name]).to include("can't be blank")
        end
      end

      context 'when user_id is missing' do
        let(:account_params) do
          {
            name: 'My Account',
            type: 'Account::Savings'
          }
        end

        it 'returns an invalid account with user error', :aggregate_failures do
          result = nil

          expect { result = create_account }.not_to change(Account::Account, :count)

          expect(result).not_to be_persisted
          expect(result.errors[:user_id]).to include("can't be blank")
        end
      end

      context 'when the name is already taken by the user' do
        before do
          create(:account, user: user, name: 'My Account', type: 'Account::Savings')
        end

        it 'returns an invalid account with uniqueness error', :aggregate_failures do
          result = nil

          expect { result = create_account }.not_to change(Account::Account, :count)

          expect(result).not_to be_persisted
          expect(result.errors[:name]).to include('já está em uso')
        end
      end
    end

    context 'when an error occurs during creation' do
      before do
        allow(ActiveRecord::Base).to receive(:transaction).and_raise(StandardError.new('Unexpected error'))
      end

      it 'returns an invalid account with the error message', :aggregate_failures do
        result = create_account

        expect(result).not_to be_persisted
        expect(result.errors[:base]).to include('Unexpected error')
      end
    end

    context 'when an error occurs during report creation' do
      before do
        allow(Reports::CreateAccountReport).to receive(:create_report)
          .and_raise(StandardError.new('Report creation failed'))
      end

      it 'rolls back the transaction' do
        expect do
          create_account
        end.not_to change(Account::Account, :count)
      end

      it 'returns an invalid account with the error message', :aggregate_failures do
        result = create_account

        expect(result).not_to be_persisted
        expect(result.errors[:base]).to include('Report creation failed')
      end
    end
  end
end
