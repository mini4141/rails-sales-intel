require "sidekiq/web"

Rails.application.routes.draw do
  get "/healthz", to: "health#show"
  get "/metrics", to: "metrics#show"
  get "/stats", to: "stats#show"

  resources :imports, only: %i[index create show]
  resources :contacts, only: %i[index show]

  mount Sidekiq::Web => "/sidekiq"
end
