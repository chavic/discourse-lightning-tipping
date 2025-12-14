# frozen_string_literal: true

# name: discourse-lightining-tipping
# about: Lightning tipping via Breez SDK Liquid (Path A, client-side custody)
# version: 0.1.0
# authors: Discourse, Breez
# url: https://github.com/discourse/discourse
# required_version: 3.3.0

enabled_site_setting :breez_tip_enabled

module ::BreezTip
  PLUGIN_NAME = "discourse-lightining-tipping"
  RECEIVER_CUSTOM_FIELD = "breez_tip_receiver"
end

register_asset "stylesheets/common/breez-tip.scss"

require_relative "lib/breez_tip/engine"
require_relative "lib/breez_tip/receiver_validator"

after_initialize do
  add_to_serializer(
    :post,
    :breez_tip_receiver,
    include_condition: -> { SiteSetting.breez_tip_enabled? },
  ) { object.user&.custom_fields&.[](BreezTip::RECEIVER_CUSTOM_FIELD) }

  add_to_serializer(
    :current_user,
    :breez_tip_receiver,
    include_condition: -> { SiteSetting.breez_tip_enabled? },
  ) { object.custom_fields[BreezTip::RECEIVER_CUSTOM_FIELD] }
end
