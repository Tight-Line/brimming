# frozen_string_literal: true

require "rails_helper"

RSpec.describe McpSetting, type: :model do
  describe "validations" do
    subject { described_class.new(key: "test_key") }

    it { is_expected.to validate_presence_of(:key) }
    it { is_expected.to validate_uniqueness_of(:key) }
  end

  describe ".get" do
    context "when setting exists" do
      before { described_class.create!(key: "test_key", value: "test_value") }

      it "returns the stored value" do
        expect(described_class.get("test_key")).to eq("test_value")
      end
    end

    context "when setting does not exist" do
      it "returns nil" do
        expect(described_class.get("unknown_key")).to be_nil
      end
    end
  end

  describe ".set" do
    context "when setting does not exist" do
      it "creates a new setting" do
        expect {
          described_class.set("new_key", "new_value")
        }.to change(described_class, :count).by(1)
      end

      it "stores the value" do
        described_class.set("new_key", "new_value")
        expect(described_class.get("new_key")).to eq("new_value")
      end

      it "stores the description" do
        described_class.set("new_key", "new_value", description: "A setting")
        expect(described_class.find_by(key: "new_key").description).to eq("A setting")
      end
    end

    context "when setting already exists" do
      before { described_class.create!(key: "existing_key", value: "old_value") }

      it "updates the value" do
        described_class.set("existing_key", "updated_value")
        expect(described_class.get("existing_key")).to eq("updated_value")
      end

      it "does not create a new record" do
        expect {
          described_class.set("existing_key", "updated_value")
        }.not_to change(described_class, :count)
      end
    end

    context "when value is blank" do
      it "stores nil" do
        described_class.set("blank_key", "")
        expect(described_class.get("blank_key")).to be_nil
      end
    end
  end

  describe ".organization_name" do
    context "when not set" do
      it "returns nil" do
        expect(described_class.organization_name).to be_nil
      end
    end

    context "when set" do
      before { described_class.organization_name = "Acme Corp" }

      it "returns the stored value" do
        expect(described_class.organization_name).to eq("Acme Corp")
      end
    end
  end

  describe ".organization_name=" do
    it "stores the value" do
      described_class.organization_name = "Test Org"
      expect(described_class.organization_name).to eq("Test Org")
    end

    it "clears the value when set to nil" do
      described_class.organization_name = "Test Org"
      described_class.organization_name = nil
      expect(described_class.organization_name).to be_nil
    end

    it "clears the value when set to blank" do
      described_class.organization_name = "Test Org"
      described_class.organization_name = ""
      expect(described_class.organization_name).to be_nil
    end
  end

  describe ".custom_server_description" do
    context "when not set" do
      it "returns nil" do
        expect(described_class.custom_server_description).to be_nil
      end
    end

    context "when set" do
      before { described_class.custom_server_description = "Custom description" }

      it "returns the stored value" do
        expect(described_class.custom_server_description).to eq("Custom description")
      end
    end
  end

  describe ".server_description" do
    context "when custom description is set" do
      before { described_class.custom_server_description = "My custom MCP description" }

      it "returns the custom description" do
        expect(described_class.server_description).to eq("My custom MCP description")
      end
    end

    context "when organization name is set but no custom description" do
      before do
        described_class.organization_name = "Acme Corp"
        described_class.custom_server_description = nil
      end

      it "returns auto-generated description with org name" do
        expect(described_class.server_description).to include("Acme Corp")
        expect(described_class.server_description).to include("Knowledge base for")
      end
    end

    context "when neither is set" do
      it "returns default description" do
        expect(described_class.server_description).to include("Brimming")
        expect(described_class.server_description).to include("Q&A knowledge base")
      end
    end
  end

  describe ".server_title" do
    context "when organization name is set" do
      before { described_class.organization_name = "Acme Corp" }

      it "returns title with org name" do
        expect(described_class.server_title).to eq("Acme Corp Knowledge Base")
      end
    end

    context "when organization name is not set" do
      it "returns default title" do
        expect(described_class.server_title).to eq("Brimming Knowledge Base")
      end
    end
  end
end
