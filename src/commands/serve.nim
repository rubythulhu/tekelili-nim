##[
  Serve Command - HTTP MCP Server

  Slim wrapper that starts HTTP transport and serves MCP using core/mcp_setup.
]##

import asyncdispatch, json, os, strutils
import ia
import ../mcp/setup

proc serveCommand*(args: seq[string]): Future[void] {.async.} =
  # Parse serve-specific arguments
  var port = 24680  # default port
  var i = 1
  while i < args.len:
    if args[i] == "--port" and i + 1 < args.len:
      try:
        port = parseInt(args[i + 1])
        i += 2
      except ValueError:
        echo "❌ Invalid port number: ", args[i + 1]
        quit(1)
    else:
      i += 1
  echo "🎭 Starting Tekelili HTTP MCP Server on port ", port

  let transport = newHttpXTransport(port = port)
  let server = newMcpServer("tekelili", "1.0.0", nil)  # No transport for setup
  
  # Set up all MCP components (tools, resources, prompts)
  await setupAllMcp(server)

  # HTTP transport serves by calling our message processor
  await transport.serve proc(msg: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    try:
      # Process the message directly using server's handle method
      return await server.handle(msg)
    except Exception as e:
      echo "Error handling message: ", e.msg
      return %*{"error": "Internal server error"}
