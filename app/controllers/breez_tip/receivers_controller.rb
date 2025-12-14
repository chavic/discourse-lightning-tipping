# frozen_string_literal: true

module ::BreezTip
  class ReceiversController < ::ApplicationController
    requires_plugin ::BreezTip::PLUGIN_NAME
    before_action :ensure_enabled
    before_action :ensure_logged_in
    before_action :ensure_can_edit_receiver

    def update
      receiver = params.require(:receiver).to_s.strip
      validator = BreezTip::ReceiverValidator.new(receiver)

      if receiver.blank?
        clear_receiver!
        return render json: success_json
      end

      unless validator.valid?
        return render json: failed_json.merge(errors: validator.errors), status: 422
      end

      current_user.custom_fields[BreezTip::RECEIVER_CUSTOM_FIELD] = receiver
      current_user.save_custom_fields

      render json: success_json.merge(receiver: receiver)
    end

    private

    def ensure_enabled
      raise Discourse::NotFound unless SiteSetting.breez_tip_enabled?
    end

    def ensure_can_edit_receiver
      guardian.ensure_can_edit!(current_user)
    end

    def clear_receiver!
      current_user.custom_fields.delete(BreezTip::RECEIVER_CUSTOM_FIELD)
      current_user.save_custom_fields
    end
  end
end
