# frozen_string_literal: true

module SolidusPacketa
  class TrackingController < ActionController::API
    def create
      config = SolidusPacketa.config
      return head :service_unavailable unless config.webhook_signing_key.present? && config.on_custody
      return head :unauthorized unless valid_signature?(config.webhook_signing_key)

      payload = request.request_parameters
      return head :ok if payload.key?("externalStatus")

      status = payload["status"]
      return head :bad_request unless status.is_a?(Hash) && status.key?("id") && status.key?("statusId")

      event = TrackingEvent.new(packet_id: status["id"], status_id: status["statusId"])
      config.on_custody.call(event.packet_id) if event.in_custody?
      head :ok
    end

    private

    def valid_signature?(key)
      timestamp = request.headers["X-Webhook-Timestamp"].to_s
      signed_at = ActiveModel::Type::Integer.new.cast(timestamp)
      return false unless signed_at && (Time.current.to_i - signed_at).abs <= 300

      expected = OpenSSL::HMAC.hexdigest("SHA256", key, "#{timestamp}.#{request.raw_post}")
      ActiveSupport::SecurityUtils.secure_compare(expected, request.headers["X-Webhook-Signature"].to_s)
    end
  end
end
