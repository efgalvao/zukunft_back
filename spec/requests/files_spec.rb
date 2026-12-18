require 'rails_helper'

RSpec.describe 'Files', type: :request do
  let(:user) { create(:user) }
  let(:other_user) { create(:user) }
  let!(:account) { create(:account, user: user, name: 'Checking', balance: 1000) }

  def upload_file(name)
    Rack::Test::UploadedFile.new(Rails.root.join('spec/fixtures/files', name).to_s, 'text/csv')
  end

  def post_upload(params)
    post '/api/v1/upload', params: { upload: params }
  end

  describe 'POST /api/v1/upload' do
    context 'with a valid bank statement' do
      it 'creates the transactions and returns the upload summary', :aggregate_failures do
        sign_in user

        expect do
          post_upload(file: upload_file('bb_statement.csv'), origin: 'bb_statement', account_id: account.id)
        end.to change(Transaction, :count).by(2)

        expect(response).to have_http_status(:created)

        body = JSON.parse(response.body)
        expect(body['status']).to eq('success')
        expect(body['message']).to eq('Arquivo enviado com sucesso.')
        expect(body['upload']).to eq(
          'origin' => 'bb_statement',
          'account_id' => account.id,
          'processed_count' => 2
        )
      end
    end

    context 'with a valid nu statement' do
      it 'creates the transactions of the file', :aggregate_failures do
        sign_in user

        expect do
          post_upload(file: upload_file('nu_statement.csv'), origin: 'nu_statement', account_id: account.id)
        end.to change(Transaction::Income, :count).by(1)

        expect(response).to have_http_status(:created)
        expect(JSON.parse(response.body)['upload']['processed_count']).to eq(1)
      end
    end

    context 'with categorized rows in the csv' do
      let!(:other_salary_category) { create(:category, user: other_user, name: 'Salário', kind: 'salary') }

      it 'creates and assigns the categories for the account owner', :aggregate_failures do
        sign_in user

        expect do
          post_upload(file: upload_file('ml_statement.csv'), origin: 'ml_statement', account_id: account.id)
        end.to change(Transaction::Income, :count).by(3)
                                                  .and change(Category, :count).by(3)

        expect(response).to have_http_status(:created)

        salary_category = user.categories.find_by(kind: 'salary')
        expect(salary_category).to have_attributes(name: 'Salário')
        expect(salary_category.id).not_to eq(other_salary_category.id)
        expect(user.categories.find_by(kind: 'earning')).to have_attributes(name: 'Proventos')
        expect(user.categories.find_by(kind: 'cashback')).to have_attributes(name: 'Cashback')

        transactions = Transaction::Income.order(:id).last(3)
        expect(transactions.map(&:category_id)).to match_array(user.categories.pluck(:id))
      end
    end

    context 'with a valid transference file' do
      let!(:receiver) { create(:account, user: user, name: 'Savings', balance: 100) }

      it 'creates the transference without requiring account_id', :aggregate_failures do
        sign_in user

        expect do
          post_upload(file: upload_file('transference.csv'), origin: 'transference')
        end.to change(Transference, :count).by(1)

        expect(response).to have_http_status(:created)

        body = JSON.parse(response.body)
        expect(body['upload']).to eq(
          'origin' => 'transference',
          'account_id' => nil,
          'processed_count' => 1
        )
        expect(Transference.last).to have_attributes(user_id: user.id, sender_id: account.id, receiver_id: receiver.id)
      end
    end

    context 'when the file is missing' do
      it 'returns 422 with a clear message', :aggregate_failures do
        sign_in user

        post_upload(origin: 'bb_statement', account_id: account.id)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)).to eq('error' => 'Arquivo não foi enviado.')
      end
    end

    context 'when the origin is missing' do
      it 'returns 422 with a clear message', :aggregate_failures do
        sign_in user

        post_upload(file: upload_file('bb_statement.csv'), account_id: account.id)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)).to eq('error' => 'Origem do arquivo não foi informada.')
      end
    end

    context 'when the origin is invalid' do
      it 'returns 422 with a clear message', :aggregate_failures do
        sign_in user

        post_upload(file: upload_file('bb_statement.csv'), origin: 'unknown_origin', account_id: account.id)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)).to eq('error' => 'Origem do arquivo inválida.')
      end
    end

    context 'when the account is missing for a statement origin' do
      it 'returns 422 with a clear message', :aggregate_failures do
        sign_in user

        post_upload(file: upload_file('bb_statement.csv'), origin: 'bb_statement')

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)).to eq('error' => 'Conta não foi informada.')
      end
    end

    context 'when the file is malformed' do
      it 'returns 422 with a clear message', :aggregate_failures do
        sign_in user

        post_upload(file: upload_file('malformed.csv'), origin: 'bb_statement', account_id: account.id)

        expect(response).to have_http_status(:unprocessable_entity)
        expect(JSON.parse(response.body)).to eq('error' => 'O arquivo enviado está malformado.')
      end
    end

    context 'when the account belongs to another user' do
      let(:other_account) { create(:account, user: other_user) }

      it 'returns 404 for a statement origin', :aggregate_failures do
        sign_in user

        post_upload(file: upload_file('bb_statement.csv'), origin: 'bb_statement', account_id: other_account.id)

        expect(response).to have_http_status(:not_found)
        expect(JSON.parse(response.body)).to eq('error' => 'Not Found')
      end

      it 'returns 404 for the transference origin when account_id is informed', :aggregate_failures do
        sign_in user

        post_upload(file: upload_file('transference.csv'), origin: 'transference', account_id: other_account.id)

        expect(response).to have_http_status(:not_found)
        expect(JSON.parse(response.body)).to eq('error' => 'Not Found')
      end
    end

    context 'when the user is not authenticated' do
      it 'returns 401' do
        post_upload(file: upload_file('bb_statement.csv'), origin: 'bb_statement', account_id: account.id)

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
