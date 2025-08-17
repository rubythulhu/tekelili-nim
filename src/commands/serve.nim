##[
  Serve Command - HTTP MCP Server

  Slim wrapper that starts HTTP transport and serves MCP using core/mcp_setup.
]##

import asyncdispatch, json
import ../core/mcp_setup
import ../mcp/protocol

proc serveCommand*(port: int = 24680): Future[void] {.async.} =
  echo "🎭 Starting Tekelili HTTP MCP Server on port ", port

  # Set up using the core MCP setup (includes all tools, resources, etc.)
  let transport = newHttpTransport("127.0.0.1", port)
  let server = await setupTekeliliMcp("embedded", ".", verbose = true, transport)

  # Start the MCP server
  await server.serve()
