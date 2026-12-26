Rails.application.routes.draw do
  get "terms", to: "pages#terms"
  get "privacy", to: "pages#privacy"

  get "about", to: "pages#about"
  get "help", to: "pages#help"
  get "updates", to: "pages#updates"

  root "home#index"

  resource :registration, only: %i[new create]
  resource :session
  resources :passwords, param: :token

  get "auth/:provider/callback", to: "omniauth_callbacks#create"
  get "auth/failure", to: "omniauth_callbacks#failure"
  resource :social_signup, only: %i[new create]

  resources :game_saves, path: "saves", only: %i[index new create edit update] do
    patch :switch, on: :member
    resource :copy, only: %i[new create], controller: "game_save_copies"
    resource :deletion, only: %i[new create], controller: "game_save_deletions"
    resource :export, only: :show, controller: "game_save_exports"
    resource :photos, only: :show, controller: "photo_downloads"
  end
  resource :import, only: %i[new create edit update show] do
    get :paste
    patch :fix
    delete :clear_fixes
    post :finish
  end

  resource :dismissed_warnings, only: %i[create destroy]
  resources :worlds, only: %i[index show]
  resources :save_lots, path: "lots", only: %i[show edit update] do
    member do
      get :basics
      get :owner
      get :value
      get :occupant
      patch :move_in
      get :notes
      get :confirm_reset
      patch :reset
    end
    resources :units, only: %i[new create edit update destroy], shallow: true
  end
  resources :households do
    get :confirm_destroy, on: :member
    resources :pets, only: %i[new create edit update destroy], shallow: true
    resources :members, only: %i[new create destroy], controller: "household_members"
    resources :sections, only: %i[edit update], controller: "household_sections"
  end

  resources :sims do
    get :confirm_destroy, on: :member
    get :random, on: :member
    resources :clubs, only: %i[new create], controller: "sim_clubs"
    resource :dynasty, only: %i[new create], controller: "sim_dynasties"
    resources :sections, only: %i[edit update], controller: "sim_sections"
  end

  resources :sims, only: [] do
    resources :relationships, only: %i[new create edit update], controller: "sim_relationships"
  end

  get "sims/:sim_id/skills", to: "sim_skills#index", as: :sim_skills

  resources :clubs do
    get :confirm_destroy, on: :member
    resources :members, only: %i[new create destroy], controller: "club_memberships"
    resources :requirements, only: %i[new create destroy], controller: "club_requirements"
    resource :hangout, only: %i[edit update], controller: "club_hangouts"
    resource :activities, only: %i[edit update], controller: "club_activities"
    resource :leader, only: %i[edit update], controller: "club_leaders"
    resource :description, only: %i[edit update], controller: "club_descriptions"
  end

  resources :dynasties do
    get :confirm_destroy, on: :member
    resources :members, only: %i[new create edit update destroy], controller: "dynasty_memberships"
    resource :head, only: %i[edit update], controller: "dynasty_heads", defaults: { role: "head" }
    resource :heir, only: %i[edit update], controller: "dynasty_heads", defaults: { role: "heir" }
    resource :standing, only: %i[edit update], controller: "dynasty_standings"
    resources :values, only: %i[edit update], controller: "dynasty_values"
    resources :relationships, only: %i[new create destroy], controller: "dynasty_relationships"
  end

  resources :mods do
    get :confirm_destroy, on: :member
    resources :attachments, only: %i[new create destroy], controller: "mod_attachments"
    resources :sections, only: %i[edit update], controller: "mod_sections"
  end
  resources :record_mods, only: %i[new create]
  resource :mod_batch, only: %i[new create] do
    post :review
  end
  resource :required_mods, only: %i[edit update]

  resource :search, only: :show

  # The photo on a Sim's, household's, lot's, club's, dynasty's or pet's page
  get "photos/:kind/:record_id/edit", to: "photos#edit", as: :edit_photo
  patch "photos/:kind/:record_id", to: "photos#update", as: :photo
  delete "photos/:kind/:record_id", to: "photos#destroy"

  # Takes the place of Rails' own upload address, which doesn't ask anyone to sign in
  post "rails/active_storage/direct_uploads", to: "photo_uploads#create"

  resource :account, only: %i[show update destroy] do
    get :confirm_destroy
    resource :email, only: %i[edit update], controller: "account_emails"
    resource :password, only: %i[edit update], controller: "account_passwords"
    resources :logins, only: :destroy, controller: "account_logins"
  end

  resources :small_businesses, only: %i[new create edit update destroy]

  get "dashboard/:list", to: "dashboard_breakdowns#show", as: :dashboard_breakdown

  resources :email_confirmations, only: %i[show create], param: :token

  resource :feedback, only: %i[new create]

  resources :guestbook_notes, path: "guestbook", only: %i[index new create destroy]

  resource :theme, only: :update                              # light or dark, kept on this device
  resource :look, only: %i[edit update], controller: "looks" # colors, background and title letters, kept with the account

  get "stats", to: "stats#show"

  get "stats/feedback", to: "feedback_reviews#index", as: :feedback_reviews
  patch "stats/feedback/:id", to: "feedback_reviews#update", as: :feedback_review

  resources :guestbook_reviews, path: "stats/guestbook", only: %i[index update destroy]

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  # root "posts#index"
end
