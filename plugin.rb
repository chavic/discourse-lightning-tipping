# frozen_string_literal: true

# name: discourse-breez-tipping
# about: Lightning tipping via Breez SDK Liquid (Path A, client-side custody)
# version: 0.1.0
# authors: Discourse, Breez
# url: https://github.com/discourse/discourse
# required_version: 3.3.0

enabled_site_setting :breez_tip_enabled

module ::BreezTip
  PLUGIN_NAME = "discourse-breez-tipping"
  RECEIVER_CUSTOM_FIELD = "breez_tip_receiver"
end

register_asset "stylesheets/common/breez-tip.scss"

require_relative "lib/breez_tip/engine"
require_relative "lib/breez_tip/receiver_validator"

add_to_serializer(:post, :breez_tip_receiver, include_condition: -> { SiteSetting.breez_tip_enabled? }) do
  object.user&.custom_fields&.[](BreezTip::RECEIVER_CUSTOM_FIELD)
end

add_to_serializer(
  :current_user,
  :breez_tip_receiver,
  include_condition: -> { SiteSetting.breez_tip_enabled? }
) do
  object.custom_fields[BreezTip::RECEIVER_CUSTOM_FIELD]
end

after_initialize do
  DiscoursePluginRegistry.tracked_post_custom_fields << BreezTip::RECEIVER_CUSTOM_FIELD
end
