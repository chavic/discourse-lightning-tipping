# frozen_string_literal: true

RSpec.describe PostSerializer do
  fab!(:user)
  fab!(:post) { Fabricate(:post, user: user) }

  before { SiteSetting.breez_tip_enabled = true }

  it "includes the receiver when tipping is enabled" do
    user.custom_fields[BreezTip::RECEIVER_CUSTOM_FIELD] = "alice@example.com"
    user.save_custom_fields

    json = described_class.new(post, scope: Guardian.new(user), root: nil).as_json

    expect(json[:breez_tip_receiver]).to eq("alice@example.com")
  end

  it "omits the receiver when the site setting is off" do
    SiteSetting.breez_tip_enabled = false

    json = described_class.new(post, scope: Guardian.new(user), root: nil).as_json

    expect(json).not_to have_key(:breez_tip_receiver)
  end
end
