# Brimming MCP Client

A lightweight stdio-to-HTTP bridge that connects Claude Desktop (or other MCP clients) to a Brimming knowledge base server.

## Installation

```bash
# From npm (when published)
npm install -g @brimming/mcp-client

# Or run directly with npx
npx @brimming/mcp-client --url http://localhost:33000/mcp --token YOUR_TOKEN

# Or from source
cd clients/node
npm install
npm link
```

## Usage

### Command Line

```bash
brimming-mcp --url http://localhost:33000/mcp --token YOUR_API_TOKEN
```

### Options

| Option | Env Variable | Description |
|--------|--------------|-------------|
| `--url, -u` | `BRIMMING_MCP_URL` | Brimming MCP endpoint URL |
| `--token, -t` | `BRIMMING_MCP_TOKEN` | API token for authentication |
| `--help, -h` | | Show help message |

### Claude Desktop Configuration

Add to `~/.config/claude/claude_desktop_config.json` (Linux/macOS) or `%APPDATA%\Claude\claude_desktop_config.json` (Windows):

```json
{
  "mcpServers": {
    "brimming": {
      "command": "npx",
      "args": [
        "@brimming/mcp-client",
        "--url", "http://localhost:33000/mcp",
        "--token", "YOUR_API_TOKEN"
      ]
    }
  }
}
```

Or using environment variables:

```json
{
  "mcpServers": {
    "brimming": {
      "command": "npx",
      "args": ["@brimming/mcp-client"],
      "env": {
        "BRIMMING_MCP_URL": "http://localhost:33000/mcp",
        "BRIMMING_MCP_TOKEN": "YOUR_API_TOKEN"
      }
    }
  }
}
```

## Getting an API Token

1. Log into your Brimming instance
2. Go to **Settings > API Tokens**
3. Click **Create New Token**
4. Copy the token (it's only shown once!)

## Available Tools

Once connected, Claude can use these tools:

| Tool | Description |
|------|-------------|
| `list_spaces` | List knowledge base spaces (categories) |
| `retrieve` | Semantic search for relevant content chunks |
| `ask` | Get AI-generated answers using RAG |
| `search` | Hybrid search for questions and articles |
| `get_question` | Fetch a complete question with answers |
| `get_article` | Fetch a complete article |
| `list_tags` | List popular tags |
| `list_questions` | Browse questions with filters |
| `list_articles` | Browse articles with filters |

## Subscription Scoping

By default, search tools only return results from your **subscribed spaces**. This matches the web UI behavior.

To search all spaces, use `all_spaces: true` in tool arguments.

## Troubleshooting

### Connection refused

Make sure the Brimming server is running and accessible at the URL you specified.

### Invalid token

Verify your API token is correct and hasn't expired. Generate a new one from Settings > API Tokens.

### No results returned

- Check if you have content in your subscribed spaces
- Try `all_spaces: true` to search everything
- Verify embedding/LLM providers are configured in the admin panel

## Development

```bash
cd clients/node
npm install

# Test locally
echo '{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"test","version":"1.0"}}}' | node src/index.js --url http://localhost:33000/mcp --token YOUR_TOKEN
```

## License

MIT
