# frozen_string_literal: true

require "rails_helper"

RSpec.describe ApiToken do
  describe "associations" do
    it { is_expected.to belong_to(:user) }
  end

  describe "validations" do
    subject { build(:api_token) }

    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_length_of(:name).is_at_most(100) }
    it { is_expected.to validate_presence_of(:token) }
    it { is_expected.to validate_uniqueness_of(:token) }
  end

  describe "has_secure_token" do
    it "generates a token on creation" do
      token = create(:api_token)
      expect(token.token).to be_present
      expect(token.token.length).to be >= 24
    end
  end

  describe "scopes" do
    describe ".active" do
      let!(:active_token) { create(:api_token) }
      let!(:future_expiry) { create(:api_token, expires_at: 1.day.from_now) }
      let!(:expired_token) { create(:api_token, expires_at: 1.day.ago) }

      it "returns tokens without expiry or with future expiry" do
        expect(described_class.active).to include(active_token, future_expiry)
        expect(described_class.active).not_to include(expired_token)
      end
    end

    describe ".expired" do
      let!(:active_token) { create(:api_token) }
      let!(:expired_token) { create(:api_token, expires_at: 1.day.ago) }

      it "returns only expired tokens" do
        expect(described_class.expired).to include(expired_token)
        expect(described_class.expired).not_to include(active_token)
      end
    end
  end

  describe "#expired?" do
    it "returns false when expires_at is nil" do
      token = build(:api_token, expires_at: nil)
      expect(token.expired?).to be false
    end

    it "returns false when expires_at is in the future" do
      token = build(:api_token, expires_at: 1.day.from_now)
      expect(token.expired?).to be false
    end

    it "returns true when expires_at is in the past" do
      token = build(:api_token, expires_at: 1.day.ago)
      expect(token.expired?).to be true
    end
  end

  describe "#touch_last_used!" do
    it "updates last_used_at timestamp" do
      token = create(:api_token, last_used_at: nil)
      expect { token.touch_last_used! }.to change { token.reload.last_used_at }.from(nil)
      expect(token.last_used_at).to be_within(1.second).of(Time.current)
    end
  end
end
