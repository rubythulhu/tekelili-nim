##[
  Tekelili MCP Server Singleton
  
  Creates and configures the main MCP server with all namespaces.
]##

import asyncdispatch
import ia
import mcp/hello, mcp/knowledge

# Create the singleton MCP server instance
let mcpServer* = newMcpServer("tekelili", "0.1.0", nil)

proc setupServer*(): Future[void] {.async.} =
  ## Set up all MCP components
  echo "🎭 Setting up Tekelili MCP Server..."
  
  # Core functionality (no namespace)
  await hello.setup(mcpServer)
  
  # Namespaced functionality  
  await knowledge.setup(mcpServer)
  
  echo "✨ Tekelili MCP Server ready!"

# Initialize immediately when imported  
when not defined(testing):
  try:
    waitFor setupServer()
  except:
    echo "Warning: Could not fully initialize server during import"