##[
  Ïa - Beautiful MCP for Nim
  Ph'nglui mglw'nafh MCP-ia R'lyeh wgah'nagl fhtagn
  
  Type-safe, magical MCP server library from the depths of R'lyeh.
  No JsonNode horror, just pure cosmic beauty.
  
  Example:
    import ia
    
    let sv = newBeautifulServer("my-server", "1.0.0", newStdioTransport())
    
    sv.tool "ping", "Echo from R'lyeh":
      type
        Params = object
          ## Ping request from mortal realm
          message: string  ## Message to echo
        
        Response = object
          ## Response from the depths  
          pong: string     ## Echoed wisdom
      
      proc(ctx: Context, params: Params): Response =
        Response(pong: "From the depths: " & params.message)
    
    waitFor sv.mcpServer.serve()
]##

# Core beautiful API
import context
import schema

# Re-export MCP foundation (now with beautiful templates)
import mcp/[server, transport, types]
export server, transport, types  # Export entire modules to get templates

# Export the beautiful stuff
export Context, newContext, warn, debug, setMeta, getMeta
export generateSchema

# Export MCP foundations (now beautiful!)
export McpServer, Transport, ServerInfo, EventKind
export newMcpServer, newStdioTransport, newHttpTransport

# Core imports for users
import asyncdispatch, json, options
export asyncdispatch, json, options

# Convenience templates
template serve*(server: McpServer): untyped =
  ## Start the beautiful server
  waitFor server.serve()

# Version constants from the depths
const
  IA_VERSION* = "1.0.0"
  IA_PROTOCOL* = "2024-11-05"
  IA_COSMIC_HORROR* = true

# The ritual greeting
when defined(iaVerbose):
  echo "Ïa! Ïa! MCP fhtagn!"
  echo "The stars are right for beautiful APIs..."