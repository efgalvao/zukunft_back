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

    resources :financings, only: %i[index show create update destroy] do
      resources :payments, only: %i[create update destroy]
    end

    scope module: 'investments' do
      resources :investments, except: %i[destroy new]
    end

    # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

    # Defines the root path route ("/")
    # root "articles#index"
  end
end
