# frozen_string_literal: true

# MCP server settings stored as key-value pairs.
#
# Usage:
#   McpSetting.organization_name           # => "My Company" or nil
#   McpSetting.organization_name = "Acme"  # update the setting
#   McpSetting.server_description          # => auto-generated or custom description
#
class McpSetting < ApplicationRecord
  validates :key, presence: true, uniqueness: true

  # Generic getter - returns nil if not set
  def self.get(key)
    find_by(key: key)&.value
  end

  # Generic setter - creates or updates
  def self.set(key, value, description: nil)
    setting = find_or_initialize_by(key: key)
    setting.value = value.presence
    setting.description = description if description.present?
    setting.save!
    setting
  end

  # Organization name - used in server description
  def self.organization_name
    get("organization_name")
  end

  def self.organization_name=(value)
    set("organization_name", value, description: "Organization name displayed in MCP server info")
  end

  # Custom server description - if blank, auto-generated from organization_name
  def self.custom_server_description
    get("server_description")
  end

  def self.custom_server_description=(value)
    set("server_description", value, description: "Custom MCP server description (overrides auto-generated)")
  end

  # Returns the effective server description for MCP clients
  # Priority: custom description > auto-generated from org name > default
  def self.server_description
    custom = custom_server_description
    return custom if custom.present?

    org = organization_name
    if org.present?
      "Knowledge base for #{org}, organized into spaces covering different topics and areas of expertise. " \
        "Use list_spaces to discover available knowledge domains before searching."
    else
      "Brimming is a Q&A knowledge base organized into spaces. " \
        "Use list_spaces first to understand available knowledge domains before searching or asking questions."
    end
  end

  # Returns the server title for MCP clients
  def self.server_title
    org = organization_name
    org.present? ? "#{org} Knowledge Base" : "Brimming Knowledge Base"
  end
end
