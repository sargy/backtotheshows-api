Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"

  namespace :api do
    namespace :v1 do
      resources :bookings, only: [:create, :show] do
        member do
          post :payment
          post :confirm
        end
      end

      resources :customers, only: [:create]

      resources :performances, only: [:index, :show] do
        resources :seats, only: [:index] do
            resource :hold, only: [:create, :destroy],
            controller: 'seat_holds'
          end
      end
      namespace :auth do
        post 'guest', to: 'guests#create'
      end
    end
  end
end
