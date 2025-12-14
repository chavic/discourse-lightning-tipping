# frozen_string_literal: true

RSpec.describe BreezTip::ReceiversController do
  fab!(:user)

  before { SiteSetting.breez_tip_enabled = true }

  it "persists the receiver for the current user" do
    sign_in(user)

    put "/breez-tip/receiver", params: { receiver: "alice@example.com" }

    expect(response.status).to eq(200)
    expect(user.reload.custom_fields[BreezTip::RECEIVER_CUSTOM_FIELD]).to eq("alice@example.com")
  end

  it "clears the receiver when blank" do
    user.custom_fields[BreezTip::RECEIVER_CUSTOM_FIELD] = "alice@example.com"
    user.save_custom_fields
    sign_in(user)

    put "/breez-tip/receiver", params: { receiver: "" }

    expect(user.reload.custom_fields[BreezTip::RECEIVER_CUSTOM_FIELD]).to be_nil
  end

  it "returns 404 when the feature is disabled" do
    SiteSetting.breez_tip_enabled = false
    sign_in(user)

    put "/breez-tip/receiver", params: { receiver: "alice@example.com" }

    expect(response.status).to eq(404)
  end
end
