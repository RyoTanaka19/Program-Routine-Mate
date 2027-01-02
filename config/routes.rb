Rails.application.routes.draw do
  devise_for :users, controllers: {
    omniauth_callbacks: "users/omniauth_callbacks",
    registrations: "users/registrations",
    sessions: "users/sessions",
    passwords: "users/passwords"
  }
resources :users, only: [ :show ] do
  member do
    get "confirm_withdrawal"
    patch "withdraw"
  end

  collection do
    # 前の「今週学習した人」とランキングの場所
    get "companions", to: redirect("/study_logs")
    get "ranking", to: redirect("/study_logs")
  end
end


  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/*
  get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker
  get "manifest" => "rails/pwa#manifest", as: :pwa_manifest

  # Defines the root path route ("/")
  # root "posts#index"
  root "static_pages#top"
  resources :study_genres, except: [ :destroy ] do
    patch :cancel, on: :member
    resources :study_logs, only: %i[ index show new create edit update destroy ] do
      collection do
        get :autocomplete
      end
    end
  end

  match "/wp-admin/*path", to: proc { [ 404, {}, [ "" ] ] }, via: :all

    get "privacy", to: "static_pages#privacy"
    get "terms", to: "static_pages#terms"
    get "images/ogp.png", to: "images#ogp", as: "images_ogp"
    get "contact", to: "contacts#new"
    post "contact", to: "contacts#create"
    get "form", to: redirect("/contact") # 前のお問い合わせの場所
    get "usage", to: "static_pages#usage"

    mount ActionCable.server => "/cable"

    resources :notifications, only: [ :index, :update ] do
      collection do
        get :latest
        patch :read_all
      end
    end

    get "calendar", to: "calendars#show"
    get "study_reminders", to: redirect("/calendar") # 前のカレンダーの場所

resources :study_logs do
  collection do
    get :autocomplete
  end

  resources :study_challenges, only: [ :new, :create, :show ] do
    resources :study_answers, only: [] do
      collection do
        get :answer
        post :submit_answer
        get :result
        get :history, to: redirect("/study_answers") # 前の回答一覧の場所
      end
    end
  end

  resources :study_comments, only: %i[create destroy edit update], shallow: true
  resource :study_like, only: %i[create destroy]
end
    resources :study_challenges, only: [ :show ]
    resources :study_badges, only: [ :index ]
    get "study_answers", to: "study_answers#history"
end
