# frozen_string_literal: true

BreezTip::Engine.routes.draw do
  put "/receiver" => "receivers#update"
end

Discourse::Application.routes.draw { mount ::BreezTip::Engine, at: "breez-tip" }
