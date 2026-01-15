#!/usr/bin/env node

/**
 * Brimming MCP Client
 *
 * A stdio-to-HTTP bridge for connecting Claude Desktop (or other MCP clients)
 * to a Brimming knowledge base server.
 *
 * Usage:
 *   brimming-mcp --url http://localhost:33000/mcp --token YOUR_API_TOKEN
 *
 * Claude Desktop config (~/.config/claude/claude_desktop_config.json):
 *   {
 *     "mcpServers": {
 *       "brimming": {
 *         "command": "npx",
 *         "args": ["@brimming/mcp-client", "--url", "http://localhost:33000/mcp", "--token", "YOUR_TOKEN"]
 *       }
 *     }
 *   }
 */

import { createInterface } from "readline";

// Parse command line arguments
function parseArgs() {
  const args = process.argv.slice(2);
  const config = {
    url: null,
    token: null,
  };

  for (let i = 0; i < args.length; i++) {
    switch (args[i]) {
      case "--url":
      case "-u":
        config.url = args[++i];
        break;
      case "--token":
      case "-t":
        config.token = args[++i];
        break;
      case "--help":
      case "-h":
        printHelp();
        process.exit(0);
    }
  }

  // Allow environment variables as fallback
  config.url = config.url || process.env.BRIMMING_MCP_URL;
  config.token = config.token || process.env.BRIMMING_MCP_TOKEN;

  if (!config.url) {
    console.error("Error: --url is required (or set BRIMMING_MCP_URL)");
    printHelp();
    process.exit(1);
  }

  if (!config.token) {
    console.error("Error: --token is required (or set BRIMMING_MCP_TOKEN)");
    printHelp();
    process.exit(1);
  }

  return config;
}

function printHelp() {
  console.error(`
Brimming MCP Client - stdio-to-HTTP bridge for MCP

Usage:
  brimming-mcp --url <URL> --token <TOKEN>
  brimming-mcp -u <URL> -t <TOKEN>

Options:
  -u, --url <URL>      Brimming MCP endpoint (e.g., http://localhost:33000/mcp)
  -t, --token <TOKEN>  API token for authentication
  -h, --help           Show this help message

Environment Variables:
  BRIMMING_MCP_URL     Default URL if --url not provided
  BRIMMING_MCP_TOKEN   Default token if --token not provided

Example Claude Desktop config:
  {
    "mcpServers": {
      "brimming": {
        "command": "npx",
        "args": ["@brimming/mcp-client", "--url", "http://localhost:33000/mcp", "--token", "YOUR_TOKEN"]
      }
    }
  }
`);
}

// Track session ID from server
let sessionId = null;

// Send a JSON-RPC message to the server
async function sendToServer(config, message) {
  const headers = {
    "Content-Type": "application/json",
    Accept: "application/json, text/event-stream",
    Authorization: `Bearer ${config.token}`,
    "MCP-Protocol-Version": "2025-06-18",
  };

  // Include session ID if we have one (required after initialize)
  if (sessionId) {
    headers["Mcp-Session-Id"] = sessionId;
  }

  try {
    const response = await fetch(config.url, {
      method: "POST",
      headers,
      body: JSON.stringify(message),
    });

    // Capture session ID from initialize response
    const newSessionId = response.headers.get("Mcp-Session-Id");
    if (newSessionId) {
      sessionId = newSessionId;
    }

    if (!response.ok) {
      const errorText = await response.text();
      return {
        jsonrpc: "2.0",
        id: message.id,
        error: {
          code: -32000,
          message: `HTTP ${response.status}: ${errorText}`,
        },
      };
    }

    // Check content type for SSE vs JSON
    const contentType = response.headers.get("Content-Type") || "";

    if (contentType.includes("text/event-stream")) {
      // Handle SSE response (streaming)
      return await handleSSEResponse(response, message.id);
    } else {
      // Regular JSON response
      return await response.json();
    }
  } catch (error) {
    return {
      jsonrpc: "2.0",
      id: message.id,
      error: {
        code: -32000,
        message: `Network error: ${error.message}`,
      },
    };
  }
}

// Handle Server-Sent Events response
async function handleSSEResponse(response, requestId) {
  const reader = response.body.getReader();
  const decoder = new TextDecoder();
  let buffer = "";
  let lastData = null;

  while (true) {
    const { done, value } = await reader.read();

    if (done) break;

    buffer += decoder.decode(value, { stream: true });

    // Parse SSE events from buffer
    const lines = buffer.split("\n");
    buffer = lines.pop() || ""; // Keep incomplete line in buffer

    for (const line of lines) {
      if (line.startsWith("data: ")) {
        const data = line.slice(6);
        if (data.trim()) {
          try {
            lastData = JSON.parse(data);
          } catch {
            // Ignore parse errors for non-JSON data
          }
        }
      }
    }
  }

  // Return the last complete JSON-RPC response
  return (
    lastData || {
      jsonrpc: "2.0",
      id: requestId,
      error: {
        code: -32000,
        message: "No response received from SSE stream",
      },
    }
  );
}

// Write a JSON-RPC message to stdout
function writeToStdout(message) {
  const json = JSON.stringify(message);
  process.stdout.write(json + "\n");
}

// Log to stderr (visible to user, not captured by MCP)
function log(message) {
  process.stderr.write(`[brimming-mcp] ${message}\n`);
}

// Main entry point
async function main() {
  const config = parseArgs();

  log(`Connecting to ${config.url}`);

  // Queue for sequential request processing
  const requestQueue = [];
  let processing = false;
  let stdinClosed = false;

  async function processQueue() {
    if (processing || requestQueue.length === 0) return;

    processing = true;

    while (requestQueue.length > 0) {
      const { line, resolve } = requestQueue.shift();

      let message;
      try {
        message = JSON.parse(line);
      } catch (error) {
        writeToStdout({
          jsonrpc: "2.0",
          id: null,
          error: {
            code: -32700,
            message: "Parse error: Invalid JSON",
          },
        });
        resolve();
        continue;
      }

      // Notifications (no id) don't get responses per JSON-RPC spec
      // Common notifications: notifications/initialized, notifications/cancelled
      if (message.id === undefined || message.id === null) {
        log(`Received notification: ${message.method} (no response needed)`);
        resolve();
        continue;
      }

      // Forward to server and write response
      const response = await sendToServer(config, message);

      // Only write non-null responses
      if (response) {
        writeToStdout(response);
      }
      resolve();
    }

    processing = false;
    checkExit();
  }

  function checkExit() {
    if (stdinClosed && requestQueue.length === 0 && !processing) {
      log("All requests complete, exiting");
      process.exit(0);
    }
  }

  // Set up readline for stdin
  const rl = createInterface({
    input: process.stdin,
    output: process.stdout,
    terminal: false,
  });

  // Process each line from stdin as a JSON-RPC message
  rl.on("line", (line) => {
    if (!line.trim()) return;

    // Add to queue and process sequentially
    new Promise((resolve) => {
      requestQueue.push({ line, resolve });
      processQueue();
    });
  });

  // Handle stdin close
  rl.on("close", () => {
    stdinClosed = true;
    checkExit();
  });

  // Handle errors
  process.on("uncaughtException", (error) => {
    log(`Uncaught exception: ${error.message}`);
    process.exit(1);
  });
}

main();
