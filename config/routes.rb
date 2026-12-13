Rails.application.routes.draw do
  devise_for :users, path: '', path_names: {
                                 sign_in: 'login',
                                 sign_out: 'logout',
                                 registration: 'signup'
                               },
                     controllers: {
                       sessions: 'users/sessions',
                       registrations: 'users/registrations'
                     }

  scope 'api/v1' do
    resources :categories, only: %i[index show create update destroy]

    scope module: 'account' do
      resources :accounts, only: %i[index show create update destroy] do
        member do
          post :consolidate_report
        end

        # Leitura dos relatórios da conta (mês corrente, mês de referência e
        # histórico). O segmento do pai chega como `params[:account_id]`.
        get :account_reports, to: 'account_reports#account_reports'
        get :current_account_report, to: 'account_reports#current_account_report'
        get :account_report, to: 'account_reports#account_report'

        resources :transactions, only: %i[index create update] do
          member do
            post :anticipate
          end
        end
      end
    end

    resources :cards, only: %i[index show create update destroy] do
      resource :invoice, only: %i[create]
    end

    resources :transferences, only: %i[index create]

    post :upload, to: 'files#upload'

    get :home, to: 'home#index'
    get :summary, to: 'home#show'
    get :past_summary, to: 'home#past_summary'
    get :transactions, to: 'home#transactions'
    get :download_month_report, to: 'home#download_month_report'

    resources :financings, only: %i[index show create update destroy] do
      resources :payments, only: %i[create update destroy]
    end

    scope module: 'investments' do
      resources :investments, only: %i[index show create update] do
        member do
          post :update_quote
          post :liquidate
        end

        resources :negotiations, only: %i[index create]
        resources :positions, only: %i[index create]
        resources :dividends, only: %i[index create]
        resources :interest_on_equities, only: %i[index create]
      end
    end

    namespace :portfolio do
      resources :targets, only: %i[index create] do
        collection do
          match :update, via: %i[patch put]
        end
      end
    end

    # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

    # Defines the root path route ("/")
    # root "articles#index"
  end
end
