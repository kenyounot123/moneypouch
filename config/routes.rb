Rails.application.routes.draw do
  namespace :transactions do
    resource :download, only: :show
    resource :suggestions, only: :show
  end
  resources :transactions, only: %i[ index create edit update destroy ] do
    resource :categorization, only: :update, module: :transactions
    resource :rule, only: :create, module: :transactions
    resource :note, only: :update, module: :transactions
    resource :exclusion, only: %i[ create destroy ], module: :transactions
    resource :merge, only: :create, module: :transactions
    resource :separation, only: :create, module: :transactions
    resource :tax_answer, only: %i[ update destroy ], module: :transactions
    resource :receipt, only: %i[ show update destroy ], module: :transactions
  end
  resource :voucher, only: :show
  resource :session, only: %i[ new create destroy ]
  resource :sandbox, only: :create
  resource :settings, only: :show
  resource :seen_release, only: :create
  resource :account, only: %i[ new create ]
  resource :first_transaction, controller: "first_transaction", only: :show
  resource :help, controller: "help", only: :show
  resource :get_started, controller: "get_started", only: :destroy

  namespace :simplefin do
    resource :access, only: %i[ new create edit update destroy ]
    resource :sync, only: :create
    resource :review, only: :show do
      resource :completion, only: :create, module: :reviews
    end
  end
  resources :bank_accounts, only: :update do
    resource :history, only: :create, module: :bank_accounts
    resource :replacement, only: :create, module: :bank_accounts
  end
  resources :rules, only: %i[ index update destroy ]
  resources :tax_labels, only: %i[ create update ]
  resources :taxes, param: :year, only: %i[ index show ] do
    resource :download, only: :show, module: :taxes
  end
  resources :categories, only: %i[ index show update destroy ] do
    resource :merge, only: :create, module: :categories
    resource :exclusion, only: %i[ create destroy ], module: :categories
  end
  resource :trends, only: :show
  resources :check_ins, path: "check-in", param: :month, only: :show do
    resources :answers, only: %i[ create destroy ], module: :check_ins
    resource :completion, only: %i[ create destroy ], module: :check_ins
  end
  resources :imports, only: %i[ new create destroy ] do
    scope module: :imports do
      resource :columns, only: %i[ edit update ]
      resource :categories, only: %i[ edit update ]
      resource :transactions, only: :create
    end
  end
  resource :mode, only: :update
  resource :registration, only: :update
  resources :passwords, param: :token, only: %i[ edit update ]
  resources :users, only: [] do
    resource :password_reset, only: :create, module: :users
  end
  resource :shortcuts, only: :update
  resource :theme, only: :update
  resource :time_zone, only: :update

  get "up" => "rails/health#show", as: :rails_health_check

  root "welcome#index"
end
