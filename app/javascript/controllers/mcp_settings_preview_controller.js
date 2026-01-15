import { Controller } from "@hotwired/stimulus"

// Live preview for MCP settings form
export default class extends Controller {
  static targets = ["orgName", "description", "previewTitle", "previewDescription"]

  connect() {
    this.update()
  }

  update() {
    const orgName = this.orgNameTarget.value.trim()
    const customDescription = this.descriptionTarget.value.trim()

    // Update title preview
    this.previewTitleTarget.textContent = orgName
      ? `${orgName} Knowledge Base`
      : "Brimming Knowledge Base"

    // Update description preview
    if (customDescription) {
      this.previewDescriptionTarget.textContent = customDescription
    } else if (orgName) {
      this.previewDescriptionTarget.textContent =
        `Knowledge base for ${orgName}, organized into spaces covering different topics and areas of expertise. ` +
        `Use list_spaces to discover available knowledge domains before searching.`
    } else {
      this.previewDescriptionTarget.textContent =
        `Brimming is a Q&A knowledge base organized into spaces. ` +
        `Use list_spaces first to understand available knowledge domains before searching or asking questions.`
    }
  }
}
