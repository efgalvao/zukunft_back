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
      resources :accounts do

        resources :transactions, only: %i[index create update]
      end

    end

      resources :cards, except: %i[edit new]

  scope module: 'investments' do
    resources :investments, except: [:destroy, :new] do
    end
  end


  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Defines the root path route ("/")
  # root "articles#index"
  end
end
