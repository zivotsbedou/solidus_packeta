# frozen_string_literal: true

Spree::Core::Engine.routes.draw do
  post "packeta/tracking/webhook", to: "/solidus_packeta/tracking#create"

  if SolidusSupport.backend_available?
    namespace :admin do
      resources :shipments, only: [] do
        resource :packeta_label, only: [:create, :show]
      end
    end
  end
end
