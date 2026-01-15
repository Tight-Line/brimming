# Project Phases

Track progress by updating status: `[ ]` pending, `[~]` in progress, `[x]` complete

## Completed Phases

### Phase 1: Project Setup `[x]`
Rails 8.1 app with PostgreSQL 17, Docker Compose, RSpec, SimpleCov (100% coverage), RuboCop, GitHub Actions CI.

### Phase 3: Core Data Models `[x]`
User, Space, Question, Answer, Vote, QuestionVote, Comment, CommentVote, SpaceSubscription, SpaceModerator.

### Phase 4: Authentication `[x]`
Devise setup, registration, login/logout, password reset, session management.

### Phase 5: Core Q&A Features `[x]`
CRUD for Questions, Answers, Comments. Voting system. Answer ordering by score.

### Phase 6: Spaces & Moderation `[x]`
Space CRUD (admin only), Pundit policies, moderator management, solved answer designation.

### Phase 7: Web UI & Navigation `[x]`
Custom CSS, responsive layout, karma system, user badges.

### Phase 8: SSO - LDAP/ActiveDirectory `[x]`
Multiple LDAP servers, group-to-space mapping, user opt-out UI.

### Phase 10: Search Integration `[x]`
PostgreSQL FTS + pgvector semantic search, hybrid search, embedding providers, Sidekiq workers.

### Phase 12: Articles `[x]`
Multiple content types (Markdown, HTML, PDF, DOCX, XLSX, Web Page), content extraction, search integration.

### Phase 13: Bookmarks `[x]`
Polymorphic bookmarks for Questions, Answers, Comments, Articles. Turbo Stream updates.

### Phase 14: Chunking & RAG `[x]`
Content chunking, chunk embeddings, RAG query pipeline, citation support, prompt engineering.

## In Progress

### Phase 11: Background Workers & Email `[~]`
- [x] Sidekiq configuration and Web UI
- [ ] User email preferences
- [ ] DigestMailer
- [ ] Scheduled digest jobs

### Phase 15: Q&A Wizard `[~]`
- [x] Core wizard workflow
- [x] Generate from Articles, topics, knowledge base
- [x] "Helpful Robot" system user with sponsorship tracking
- [ ] Generate from uploaded documents
- [ ] Import from external FAQ sources
- [ ] Special FAQ styling/badge in UI

### Phase 18: Helm Chart Foundation `[x]`
- [x] Chart structure with Chart.yaml, values.yaml, templates
- [x] App deployment with replicas, HPA, health probes, PDB
- [x] Sidekiq worker deployment with memory optimization
- [x] Database migration job (Helm hook, runs before app)
- [x] Seed job (creates single admin user on fresh install)
- [x] Internal PostgreSQL StatefulSet with pgvector/pg_trgm
- [x] External PostgreSQL support
- [x] Valkey subchart integration
- [x] External Valkey/Redis support
- [x] ConfigMaps and Secrets with checksum annotations
- [x] Ingress configuration with TLS support
- [x] Service Account and RBAC
- [x] helm-unittest test suites
- [~] Firecrawl deployment (templates exist but disabled - requires RabbitMQ)

### Phase 17: MCP Server `[x]`
Brimming as knowledge base backend for AI assistants via Model Context Protocol.

- [x] MCP Streamable HTTP transport (spec 2025-06-18)
- [x] All 9 tools: `list_spaces`, `retrieve`, `ask`, `search`, `get_question`, `get_article`, `list_tags`, `list_questions`, `list_articles`
- [x] API Token authentication (user-scoped tokens, admin oversight UI)
- [x] Subscription scoping (`all_spaces`, `space_ids` parameters)
- [x] Session security (user-bound sessions, sliding expiration)
- [x] Node.js stdio-to-HTTP bridge for Claude Desktop (`clients/node/`)
- [x] Admin UI for MCP settings (organization name, server description)
- [x] Origin validation (DNS rebinding protection)

## Not Started

### Phase 16: REST API & Swagger
API namespace with versioning, token auth, Swagger/OpenAPI docs.

### Phase 19: SSO - Social Providers
Google, Facebook, LinkedIn, GitHub, GitLab via OmniAuth.

### Phase 20: Tag Management
Full tag lifecycle with AI-assisted tagging.

**Tag Administration**
- [ ] Space admins can manage tags for their space (CRUD)
- [ ] Tags have descriptions to guide AI classification
- [ ] Tags are scoped to individual spaces (not shared)
- [ ] Tag management UI in space admin section

**AI-Suggested Tags**
- [ ] Suggest tags when creating/editing questions via UI
- [ ] Suggest tags when creating/editing articles via UI
- [ ] AI compares content against tag descriptions to rank suggestions
- [ ] Users can accept/reject/modify suggested tags

**Auto-Tagging (API/MCP)**
- [ ] Auto-assign tags for content created via API
- [ ] Auto-assign tags for content created via MCP (Phase 17)
- [ ] Background job for bulk re-tagging existing content

**Tag Discovery**
- [ ] Suggest new tags based on review of untagged content in space
- [ ] Identify content clusters that lack appropriate tags
- [ ] Admin review workflow for proposed new tags
