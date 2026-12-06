# frozen_string_literal: true

require "spec_helper"

RSpec.describe "Packeta push tracking", type: :request do
  let(:accepted) { [] }
  let(:key) { "fixture-key" }

  before do
    allow(SolidusPacketa.config).to receive(:webhook_signing_key).and_return(key)
    allow(SolidusPacketa.config).to receive(:on_custody).and_return(->(id) { accepted << id })
  end

  def notify(payload, signing_key: key, timestamp: Time.current.to_i)
    body = payload.to_json
    signature = OpenSSL::HMAC.hexdigest("SHA256", signing_key, "#{timestamp}.#{body}")
    post "/packeta/tracking/webhook", params: body, headers: {"CONTENT_TYPE" => "application/json",
                                                              "X-Webhook-Timestamp" => timestamp.to_s, "X-Webhook-Signature" => signature}
  end

  it "casts signed custody events and ignores registration and external-carrier notices" do
    notify({status: {id: 123, statusId: 1}})
    notify({externalStatus: {id: 123}})
    notify({status: {id: 123, statusId: "2"}})
    expect(response).to have_http_status(:ok)
    expect(accepted).to eq(["123"])
  end

  it "rejects invalid signatures and expired timestamps" do
    notify({status: {id: 123, statusId: 2}}, signing_key: "incorrect")
    expect(response).to have_http_status(:unauthorized)
    notify({status: {id: 123, statusId: 2}}, timestamp: 10.minutes.ago.to_i)
    expect(response).to have_http_status(:unauthorized)
    expect(accepted).to be_empty
  end
end
