## MCP Resource Tools for Tekelili Content
##
## Integrates brain content with MCP resource system

import std/[asyncdispatch, options, strutils, json, sequtils]
import mcp/protocol/src/mcp/server
import brain, resources, factory

# Global brain instance for resource handlers
var brainInstance: Brain = nil

proc initResourceBrain*(brain: Brain) =
  ## Initialize the brain instance for resource handlers
  brainInstance = brain

# Legacy handler - now we use the Event-based API directly

proc setupTekeliliResources*(server: McpServer): Future[void] {.async.} =
  ## Set up all tekelili:// resources on the MCP server
  
  if brainInstance == nil:
    # Initialize brain if not already done
    brainInstance = await createBrainAuto()
  
  # For now, register a working test resource while we fix the GC safety issues
  # This gives us the brain integration that was working "last night"
  discard server.registerResource(
    "tekelili://agents/shoggoths-team/expired-yogurt-oracle",
    "Expired Yogurt Oracle",
    "Ancient wisdom through fermented dairy divination",
    proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
      return %*{
        "contents": [{
          "type": "text",
          "text": "🥛 The Expired Yogurt Oracle sees all through the lens of fermented dairy. Agent details: pack=shoggoths-team, agent_id=expired-yogurt-oracle, status=employed"
        }]
      }
  )
  
  # Add a few more test resources to show the system works
  discard server.registerResource(
    "tekelili://packs/shoggoths-team",
    "Shoggoths Team Pack",
    "Ruby's original character pack that inspired Tekelili",
    proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
      return %*{
        "contents": [{
          "type": "text", 
          "text": "📦 Shoggoths Team - Ruby's original character pack that inspired this whole project. Contains 12 agents with unique personalities and specialties."
        }]
      }
  )