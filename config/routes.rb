Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Defines the root path route ("/")
  # root "posts#index"

  mount ActionCable.server => '/cable'

  resources :players, only: [:create, :destroy]

  resources :rooms, only: [:index, :create] do
    member do
      get :state, to: "rooms#game_state"
      post :join
      post :leave
      post :start
      post :action, to: "rooms#player_action"
      post :next_phase
      post :end, to: "rooms#end_game"
    end
  end
end
