# Phase 17: MCP Server Specification

**Status:** Step 1-2 Implemented (SSE transport + all tools)
**Author:** Claude
**Date:** 2026-01-14
**MCP Spec Version:** 2025-06-18 (Streamable HTTP)

---

## Overview

Expose Brimming as a knowledge base backend for AI assistants via the [Model Context Protocol (MCP)](https://modelcontextprotocol.io/). This enables AI tools like Claude Desktop, Cursor, and custom agents to query the Q&A platform semantically.

## Architecture

```
┌─────────────────┐                        ┌──────────────────────┐
│  AI Assistant   │    HTTP/SSE            │  Brimming Rails App  │
│  (Claude, etc.) │ ◄────────────────────► │  /mcp/sse endpoint   │
└─────────────────┘                        └──────────┬───────────┘
                                                      │
        ┌─────────────────────┐             ┌─────────▼───────────┐
        │  Lightweight Client │   stdio     │   Existing Services │
        │  (Node.js/Python)   │ ◄─────────► │  - AiAnswerService  │
        └─────────────────────┘             │  - HybridQueryService│
              For local use                 │  - ChunkVectorQuery │
                                            └─────────────────────┘
```

### Transport Strategy

| Transport | Priority | Use Case |
|-----------|----------|----------|
| **SSE** | Primary | Remote clients, Claude Desktop, Cursor, web-based agents |
| **stdio** | Secondary | Local CLI tools via lightweight Node.js/Python bridge |

**SSE is the primary transport.** Most users will connect remotely to a deployed Brimming instance.

For local/offline use, provide a thin **Node.js or Python client** that:
- Connects to Brimming's SSE endpoint
- Exposes stdio interface for Claude Desktop
- Avoids requiring users to install Ruby

---

## Tools

### Core Tools

#### 1. `list_spaces`

Discover available knowledge domains. Space descriptions help AI clients understand which spaces are relevant to a query.

**Arguments:**

| Param | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `include_counts` | boolean | No | false | Include question/article counts |

**Returns:**
```json
{
  "spaces": [
    {
      "id": 1,
      "name": "Human Resources",
      "slug": "human-resources",
      "description": "Employee policies, benefits enrollment, PTO requests, onboarding procedures, performance reviews, and workplace conduct guidelines. Use for questions about company HR policies, not general career advice.",
      "question_count": 45,
      "article_count": 12
    }
  ]
}
```

**Implementation:**
```ruby
Space.all.order(:name).map do |space|
  {
    id: space.id,
    name: space.name,
    slug: space.slug,
    description: space.description,
    question_count: include_counts ? space.questions.count : nil,
    article_count: include_counts ? space.articles.count : nil
  }.compact
end
```

---

#### 2. `retrieve`

Semantic search for relevant content chunks. Returns raw context for the AI to synthesize.

**Arguments:**

| Param | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `query` | string | Yes | - | Natural language search query |
| `space_ids` | integer[] | No | all | Filter to specific spaces |
| `types` | string[] | No | both | Content types: `["Question", "Article"]` |
| `limit` | integer | No | 10 | Max results (max: 50) |
| `similarity_threshold` | float | No | provider default | Override threshold (0.0-1.0) |

**Returns:**
```json
{
  "results": [
    {
      "chunk_id": 42,
      "content": "The chunk text content...",
      "similarity_score": 0.87,
      "source": {
        "type": "Question",
        "id": 123,
        "slug": "how-to-configure-ldap",
        "title": "How to configure LDAP authentication?",
        "path": "/questions/how-to-configure-ldap",
        "url": "https://brimming.example.com/questions/how-to-configure-ldap"
      },
      "space": {
        "id": 1,
        "slug": "security",
        "name": "Security",
        "description": "Application security, authentication protocols, authorization patterns, vulnerability assessment, and secure coding practices."
      },
      "position": "start"
    }
  ],
  "total_found": 15,
  "similarity_threshold_used": 0.28,
  "embedding_provider": "openai"
}
```

**Implementation:**
```ruby
service = Search::ChunkVectorQueryService.new(
  q: query,
  space_id: space_ids&.first,
  types: types || %w[Question Article],
  limit: [limit || 10, 50].min,
  similarity_threshold: similarity_threshold
)
result = service.call

result.hits.map do |hit|
  space = extract_space(hit.chunkable)
  {
    chunk_id: hit.best_chunk.id,
    content: hit.best_chunk.content,
    similarity_score: hit.score,
    source: format_source(hit.chunkable),
    space: {
      id: space.id,
      slug: space.slug,
      name: space.name,
      description: space.description
    },
    position: hit.best_chunk.position
  }
end
```

---

#### 3. `ask`

Full RAG pipeline: retrieve relevant chunks and synthesize an answer using the configured LLM.

**Arguments:**

| Param | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `question` | string | Yes | - | Natural language question |
| `space_id` | integer | No | all | Filter to a specific space |
| `include_sources` | boolean | No | true | Include source citations |
| `chunk_limit` | integer | No | space/global default | Max chunks for context |

**Returns:**
```json
{
  "answer": "To configure LDAP authentication, navigate to Admin > LDAP Servers and...",
  "sources": [
    {
      "number": 1,
      "type": "Question",
      "id": 123,
      "slug": "how-to-configure-ldap",
      "title": "How to configure LDAP authentication?",
      "path": "/questions/how-to-configure-ldap",
      "url": "https://brimming.example.com/questions/how-to-configure-ldap",
      "excerpt": "The LDAP configuration requires...",
      "space": {
        "id": 5,
        "slug": "security",
        "name": "Security",
        "description": "Application security, authentication protocols, authorization patterns, vulnerability assessment, and secure coding practices."
      }
    },
    {
      "number": 2,
      "type": "Article",
      "id": 45,
      "slug": "ldap-setup-guide",
      "title": "LDAP Setup Guide",
      "path": "/articles/ldap-setup-guide",
      "url": "https://brimming.example.com/articles/ldap-setup-guide",
      "excerpt": "This guide covers enterprise LDAP...",
      "space": {
        "id": 5,
        "slug": "security",
        "name": "Security",
        "description": "Application security, authentication protocols, authorization patterns, vulnerability assessment, and secure coding practices."
      }
    }
  ],
  "from_knowledge_base": true,
  "chunks_used": 5,
  "llm_provider": "anthropic"
}
```

**Implementation:**
```ruby
result = Search::AiAnswerService.call(
  query: question,
  space: space_id ? Space.find(space_id) : nil,
  chunk_limit: chunk_limit
)

sources = result.sources.map do |source|
  space = find_space_for_source(source)
  source.merge(
    space: {
      id: space.id,
      slug: space.slug,
      name: space.name,
      description: space.description
    }
  )
end

{
  answer: result.answer,
  sources: include_sources ? sources : [],
  from_knowledge_base: result.from_knowledge_base,
  chunks_used: result.chunks_used,
  llm_provider: LlmProvider.default_provider&.provider_type
}
```

---

### Additional Read-Only Tools

#### 4. `search`

Hybrid search (vector + keyword) returning Questions and Articles with full metadata.

**Arguments:**

| Param | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `query` | string | Yes | - | Search query |
| `space_id` | integer | No | all | Filter to specific space |
| `type` | string | No | both | `"Question"` or `"Article"` |
| `sort` | string | No | relevance | `relevance`, `newest`, `oldest`, `votes`, `activity` |
| `page` | integer | No | 1 | Page number |
| `per_page` | integer | No | 20 | Results per page (max: 50) |

**Returns:**
```json
{
  "results": [
    {
      "type": "Question",
      "id": 123,
      "slug": "how-to-configure-ldap",
      "title": "How to configure LDAP authentication?",
      "excerpt": "I need to set up LDAP for our Rails app...",
      "path": "/questions/how-to-configure-ldap",
      "url": "https://brimming.example.com/questions/how-to-configure-ldap",
      "vote_score": 15,
      "answer_count": 3,
      "has_accepted_answer": true,
      "created_at": "2024-01-15T10:30:00Z",
      "author": {
        "username": "sarah.chen",
        "display_name": "Sarah Chen"
      },
      "space": {
        "id": 5,
        "slug": "security",
        "name": "Security",
        "description": "Application security, authentication protocols..."
      },
      "tags": ["ldap", "authentication", "rails"]
    }
  ],
  "total": 42,
  "page": 1,
  "per_page": 20,
  "total_pages": 3,
  "search_mode": "vector"
}
```

**Implementation:** Wraps `Search::HybridQueryService`

---

#### 5. `get_question`

Fetch a specific question with all answers, comments, and metadata.

**Arguments:**

| Param | Type | Required | Description |
|-------|------|----------|-------------|
| `slug` | string | Yes | Question slug |

**Returns:**
```json
{
  "question": {
    "id": 123,
    "slug": "how-to-configure-ldap",
    "title": "How to configure LDAP authentication?",
    "body": "Full markdown body...",
    "path": "/questions/how-to-configure-ldap",
    "url": "https://brimming.example.com/questions/how-to-configure-ldap",
    "vote_score": 15,
    "views_count": 234,
    "created_at": "2024-01-15T10:30:00Z",
    "updated_at": "2024-01-16T08:00:00Z",
    "author": {
      "username": "sarah.chen",
      "display_name": "Sarah Chen"
    },
    "space": {
      "id": 5,
      "slug": "security",
      "name": "Security",
      "description": "Application security..."
    },
    "tags": ["ldap", "authentication"]
  },
  "answers": [
    {
      "id": 456,
      "body": "Full markdown body...",
      "vote_score": 8,
      "is_accepted": true,
      "created_at": "2024-01-15T14:00:00Z",
      "author": {
        "username": "marcus.johnson",
        "display_name": "Marcus Johnson"
      },
      "comments": [
        {
          "id": 789,
          "body": "Great answer!",
          "author": { "username": "elena.rodriguez" },
          "created_at": "2024-01-15T15:00:00Z"
        }
      ]
    }
  ],
  "comments": []
}
```

---

#### 6. `get_article`

Fetch a specific article with full content.

**Arguments:**

| Param | Type | Required | Description |
|-------|------|----------|-------------|
| `slug` | string | Yes | Article slug |

**Returns:**
```json
{
  "article": {
    "id": 45,
    "slug": "ldap-setup-guide",
    "title": "LDAP Setup Guide",
    "body": "Full markdown/HTML content...",
    "path": "/articles/ldap-setup-guide",
    "url": "https://brimming.example.com/articles/ldap-setup-guide",
    "content_type": "markdown",
    "vote_score": 12,
    "created_at": "2024-01-10T09:00:00Z",
    "updated_at": "2024-01-20T11:00:00Z",
    "author": {
      "username": "admin",
      "display_name": "Admin"
    },
    "spaces": [
      {
        "id": 5,
        "slug": "security",
        "name": "Security",
        "description": "Application security..."
      },
      {
        "id": 1,
        "slug": "devops",
        "name": "DevOps",
        "description": "CI/CD pipelines, container orchestration..."
      }
    ],
    "source_url": "https://example.com/ldap-docs"
  }
}
```

---

#### 7. `list_tags`

List tags in a space for filtering and discovery.

**Arguments:**

| Param | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `space_id` | integer | No | all | Filter to specific space |
| `limit` | integer | No | 50 | Max tags to return |

**Returns:**
```json
{
  "tags": [
    { "name": "authentication", "question_count": 23 },
    { "name": "ldap", "question_count": 15 },
    { "name": "oauth", "question_count": 12 }
  ]
}
```

---

#### 8. `list_questions`

List questions with filtering options.

**Arguments:**

| Param | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `space_id` | integer | No | all | Filter to specific space |
| `tag` | string | No | - | Filter by tag name |
| `unanswered` | boolean | No | false | Only show unanswered |
| `sort` | string | No | newest | `newest`, `oldest`, `votes`, `activity` |
| `page` | integer | No | 1 | Page number |
| `per_page` | integer | No | 20 | Results per page (max: 50) |

**Returns:** Same structure as `search` results, but without similarity scores.

---

#### 9. `list_articles`

List articles with filtering options.

**Arguments:**

| Param | Type | Required | Default | Description |
|-------|------|----------|---------|-------------|
| `space_id` | integer | No | all | Filter to specific space |
| `content_type` | string | No | all | `markdown`, `pdf`, `webpage`, etc. |
| `sort` | string | No | newest | `newest`, `oldest`, `votes` |
| `page` | integer | No | 1 | Page number |
| `per_page` | integer | No | 20 | Results per page (max: 50) |

**Returns:**
```json
{
  "articles": [
    {
      "id": 45,
      "slug": "ldap-setup-guide",
      "title": "LDAP Setup Guide",
      "excerpt": "First 200 chars of content...",
      "path": "/articles/ldap-setup-guide",
      "url": "https://brimming.example.com/articles/ldap-setup-guide",
      "content_type": "markdown",
      "vote_score": 12,
      "created_at": "2024-01-10T09:00:00Z",
      "author": { "username": "admin", "display_name": "Admin" },
      "spaces": [
        { "id": 5, "slug": "security", "name": "Security", "description": "..." }
      ]
    }
  ],
  "total": 23,
  "page": 1,
  "per_page": 20,
  "total_pages": 2
}
```

---

## URL Configuration

All source citations include both `path` (relative) and `url` (full) fields:

- **`path`**: Relative path like `/questions/how-to-configure-ldap`
- **`url`**: Full URL like `https://brimming.example.com/questions/how-to-configure-ldap`

The full URL uses the `BRIMMING_BASE_URL` environment variable, which may differ from the internal service address:

```bash
# Docker/K8s: internal service runs on port 3000, but exposed externally on 33000
BRIMMING_BASE_URL=http://localhost:33000

# Production: behind reverse proxy with custom domain
BRIMMING_BASE_URL=https://kb.example.com
```

This allows MCP clients to generate correct links for end users without knowing the deployment topology.

---

## Tool Descriptions for `tools/list`

The MCP `tools/list` response advertises available tools to AI clients. Clear, actionable descriptions help the AI decide which tool to use.

### Proposed Tool Advertisements

```json
{
  "tools": [
    {
      "name": "list_spaces",
      "description": "List all knowledge base spaces (categories). Each space contains Articles (documentation) and Questions (with answers) - these are the fundamental content types returned by all other retrieval tools. Each space has a description explaining what topics belong there. IMPORTANT: Call this first before using other tools. Understanding which spaces cover which topics is essential - using the wrong space will produce answers from the wrong knowledge domain. Space descriptions help you route queries correctly.",
      "inputSchema": { ... }
    },
    {
      "name": "retrieve",
      "description": "Semantic search for relevant content chunks (RAG retrieval). Returns raw text excerpts from Articles and Questions with source citations and space information. Use this when you want to gather context and synthesize your own answer, or when you need multiple perspectives on a topic. IMPORTANT: When presenting or synthesizing retrieved information, always clearly indicate which space each piece of information came from - this helps users verify the information source is appropriate for their query.",
      "inputSchema": { ... }
    },
    {
      "name": "ask",
      "description": "Ask a question and get a synthesized answer from the knowledge base. The server's LLM generates the answer using RAG. Use this for direct questions when you want a ready-made answer with citations. If no relevant content exists in the knowledge base, the response will be marked with 'from_knowledge_base: false' indicating it was generated from general knowledge. IMPORTANT: You must preserve and communicate this distinction to users - general knowledge answers are not verified against the organization's knowledge base. When presenting answers, clearly indicate which space(s) the information came from.",
      "inputSchema": { ... }
    },
    {
      "name": "search",
      "description": "Hybrid search (semantic + keyword) for Questions and Articles. Returns result metadata only (titles, vote scores, answer counts, authorship, space info) - NOT the actual content. Use this to find relevant items, then call get_question or get_article to fetch full content. Use for browsing or finding specific content by keywords. When presenting results, indicate which space each result belongs to so users can assess relevance.",
      "inputSchema": { ... }
    },
    {
      "name": "get_question",
      "description": "Fetch a complete Question with all its Answers and comments. Use this after finding a relevant question via search or retrieve to get the full discussion thread including the accepted answer if one exists.",
      "inputSchema": { ... }
    },
    {
      "name": "get_article",
      "description": "Fetch a complete Article with full content. Use this after finding a relevant article via search or retrieve to read the entire document.",
      "inputSchema": { ... }
    },
    {
      "name": "list_tags",
      "description": "List popular tags in the knowledge base, optionally filtered by space. Use this to discover what topics are well-covered and to help users narrow their searches.",
      "inputSchema": { ... }
    },
    {
      "name": "list_questions",
      "description": "Browse Questions with filtering by space, tag, or answered status. Use this for exploration when the user wants to see what questions exist rather than searching for specific content. Returns metadata only - use get_question for full content.",
      "inputSchema": { ... }
    },
    {
      "name": "list_articles",
      "description": "Browse Articles with filtering by space or content type. Use this for exploration when the user wants to see available documentation rather than searching for specific content. Returns metadata only - use get_article for full content.",
      "inputSchema": { ... }
    }
  ]
}
```

---

## Authentication

### Option A: API Token (Recommended)

```ruby
class McpApiToken < ApplicationRecord
  belongs_to :user  # For audit trail
  encrypts :token

  enum access_level: { read_only: 0, read_write: 1 }
  serialize :allowed_space_ids, Array  # nil = all spaces
end
```

Token passed via `Authorization: Bearer <token>` header.

### Option B: No Auth (Private Deployment)

```ruby
MCP_REQUIRE_AUTH=false  # Trust all connections
```

---

## Error Handling

Standard JSON-RPC 2.0 error codes plus custom application errors:

| Code | Meaning |
|------|---------|
| -32001 | No embedding provider configured |
| -32002 | No LLM provider configured |
| -32003 | Space not found |
| -32004 | Question not found |
| -32005 | Article not found |
| -32006 | Rate limit exceeded |

---

## Implementation Plan

### Step 0: Tool Description Review
- [ ] Draft `tools/list` response with all tool descriptions
- [ ] Review descriptions for clarity and AI-friendliness
- [ ] Ensure descriptions guide AI to correct tool selection
- [ ] Get feedback before proceeding to implementation

### Step 1: SSE Transport & Core Framework
- [ ] Create `Mcp::SseController` with SSE streaming
- [ ] Implement JSON-RPC message parsing
- [ ] Implement tool registry and dispatcher
- [ ] Add `POST /mcp/sse` and `GET /mcp/sse` routes
- [ ] Add request/response logging

### Step 2: All Read-Only Tools
- [ ] `list_spaces` - Space discovery
- [ ] `retrieve` - Semantic chunk search (wraps ChunkVectorQueryService)
- [ ] `ask` - RAG answer (wraps AiAnswerService)
- [ ] `search` - Hybrid search (wraps HybridQueryService)
- [ ] `get_question` - Full question with answers
- [ ] `get_article` - Full article content
- [ ] `list_tags` - Tag discovery
- [ ] `list_questions` - Question browsing
- [ ] `list_articles` - Article browsing

### Step 3: Authentication
- [ ] Create `McpApiToken` model and migration
- [ ] Add token validation middleware
- [ ] Admin UI for token management
- [ ] Space-scoped token support

### Step 4: Lightweight Local Client
- [ ] Create `clients/node/` directory with package.json
- [ ] Implement Node.js SSE client with stdio bridge
- [ ] Or: Create `clients/python/` with pyproject.toml
- [ ] Publish to npm/PyPI for easy installation
- [ ] Document Claude Desktop configuration

### Step 5: Documentation & Testing
- [ ] Request specs for all tools
- [ ] Integration test with Claude Desktop
- [ ] User documentation
- [ ] Example prompts and workflows

---

## File Structure

```
app/
├── controllers/
│   └── mcp/
│       └── sse_controller.rb       # Primary SSE endpoint
├── services/
│   └── mcp/
│       ├── dispatcher.rb           # Tool routing
│       ├── response_builder.rb     # JSON-RPC response formatting
│       └── tools/
│           ├── base.rb
│           ├── list_spaces.rb
│           ├── retrieve.rb
│           ├── ask.rb
│           ├── search.rb
│           ├── get_question.rb
│           ├── get_article.rb
│           ├── list_tags.rb
│           ├── list_questions.rb
│           └── list_articles.rb
└── models/
    └── mcp_api_token.rb

clients/
├── node/
│   ├── package.json
│   ├── src/
│   │   └── index.js               # SSE → stdio bridge
│   └── README.md
└── python/
    ├── pyproject.toml
    ├── brimming_mcp/
    │   └── __init__.py            # SSE → stdio bridge
    └── README.md

config/
├── routes.rb                      # /mcp/sse route
└── mcp.yml                        # MCP configuration
```

---

## Configuration

```yaml
# config/mcp.yml
default: &default
  require_auth: <%= ENV.fetch('MCP_REQUIRE_AUTH', 'true') %>
  rate_limit:
    requests_per_minute: 60
    burst: 10
  tools:
    retrieve:
      max_limit: 50
      default_limit: 10
    ask:
      max_chunk_limit: 20
    search:
      max_per_page: 50

development:
  <<: *default
  require_auth: false

production:
  <<: *default
```

---

## Usage Examples

### Remote SSE Connection

```bash
# Direct SSE connection (for testing)
curl -N -H "Authorization: Bearer mcp_xxx" \
  https://brimming.example.com/mcp/sse
```

### Claude Desktop with Node.js Client

```json
{
  "mcpServers": {
    "brimming": {
      "command": "npx",
      "args": ["@brimming/mcp-client", "--url", "https://brimming.example.com/mcp/sse", "--token", "mcp_xxx"]
    }
  }
}
```

### Claude Desktop with Python Client

```json
{
  "mcpServers": {
    "brimming": {
      "command": "uvx",
      "args": ["brimming-mcp", "--url", "https://brimming.example.com/mcp/sse", "--token", "mcp_xxx"]
    }
  }
}
```

### Example AI Workflow

```
User: What's our policy on remote work?

AI: [calls list_spaces() to understand available domains]
    [sees "Human Resources" space with description mentioning policies]
    [calls retrieve("remote work policy", space_ids=[hr_space_id])]
    [receives relevant chunks about WFH policy]

    Based on the HR knowledge base, your remote work policy states...

    Sources:
    - [Remote Work Guidelines](/articles/remote-work-guidelines)
    - [WFH Equipment Policy](/questions/what-equipment-for-wfh)
```

---

## Security Considerations

1. **Read-only by design** - No write operations in Phase 17
2. **Token rotation** - Tokens should be rotatable without downtime
3. **Audit logging** - Log all MCP requests with token identity
4. **Space scoping** - Tokens can be restricted to specific spaces
5. **Rate limiting** - Prevent abuse, especially on `ask` (LLM costs)

---

## Success Metrics

- Claude Desktop can connect via Node.js/Python client
- Direct SSE connections work from remote clients
- `retrieve` returns relevant chunks with <500ms latency (p95)
- `ask` returns synthesized answers with <5s latency (p95)
- AI clients correctly select tools based on descriptions
- Zero auth bypass vulnerabilities
- 100% test coverage
