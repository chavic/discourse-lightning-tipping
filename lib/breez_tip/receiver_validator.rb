# frozen_string_literal: true

module BreezTip
  class ReceiverValidator
    MAX_LENGTH = 200

    def initialize(receiver)
      @receiver = receiver.to_s.strip
      @errors = []
    end

    attr_reader :errors

    def valid?
      @errors.clear
      validate_presence
      validate_length
      validate_whitespace
      validate_format
      errors.empty?
    end

    private

    def validate_presence
      errors << I18n.t("breez_tip.validation.receiver_missing") if @receiver.blank?
    end

    def validate_length
      if @receiver.length > MAX_LENGTH
        errors << I18n.t("breez_tip.validation.receiver_too_long", max: MAX_LENGTH)
      end
    end

    def validate_whitespace
      errors << I18n.t("breez_tip.validation.receiver_whitespace") if @receiver.match?(/\s/)
    end

    def validate_format
      return if errors.present?

      return if lightning_address? || lnurl? || url_like?

      errors << I18n.t("breez_tip.validation.receiver_invalid")
    end

    def lightning_address?
      @receiver.match?(/\A[^@\s]+@[^@\s]+\.[^@\s]+\z/)
    end

    def lnurl?
      @receiver.downcase.start_with?("lnurl")
    end

    def url_like?
      @receiver.match?(%r{\Ahttps?://})
    end
  end
end
