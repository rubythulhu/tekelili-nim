##[
  Srcidx Integration - Embedded srcidx tools
  
  Provides srcidx code search functionality as embedded tools
  that can be merged into the main tekelili tool registry.
]##

import asyncdispatch, json, strutils
import mcp/protocol/mcp

# =============================================================================
# SRCIDX TOOL IMPLEMENTATIONS
# =============================================================================

proc createSearchCodeTool(indexPath: string): Tool =
  proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    let query = args{"query"}.getStr("")
    let limit = args{"limit"}.getInt(10)
    
    # For now, return a mock response
    # TODO: Integrate actual srcidx search logic
    return %*{
      "query": query,
      "results": [],
      "total": 0,
      "backend": "embedded-srcidx",
      "indexPath": indexPath,
      "limit": limit,
      "note": "Embedded srcidx integration - search logic not yet implemented"
    }
  
  return newTool(
    name = "search_code_index",
    description = "Search for code using embedded srcidx semantic search",
    input = %*{
      "type": "object",
      "properties": {
        "query": {
          "type": "string",
          "description": "Search query for code"
        },
        "limit": {
          "type": "integer", 
          "description": "Maximum number of results",
          "default": 10
        }
      },
      "required": ["query"]
    },
    output = %*{
      "type": "object",
      "properties": {
        "query": {"type": "string"},
        "results": {"type": "array"},
        "total": {"type": "integer"},
        "backend": {"type": "string"},
        "indexPath": {"type": "string"}
      }
    },
    handler = handler
  )

proc createRebuildIndexTool(indexPath: string): Tool =
  proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    let incremental = args{"incremental"}.getBool(false)
    
    # For now, return a mock response
    # TODO: Integrate actual srcidx rebuild logic
    return %*{
      "status": "completed",
      "indexPath": indexPath,
      "incremental": incremental,
      "filesIndexed": 0,
      "backend": "embedded-srcidx",
      "note": "Embedded srcidx integration - rebuild logic not yet implemented"
    }
  
  return newTool(
    name = "rebuild_code_index",
    description = "Force rebuild the embedded srcidx code index",
    input = %*{
      "type": "object",
      "properties": {
        "incremental": {
          "type": "boolean",
          "description": "Use incremental rebuild if possible",
          "default": false
        }
      }
    },
    output = %*{
      "type": "object",
      "properties": {
        "status": {"type": "string"},
        "indexPath": {"type": "string"},
        "incremental": {"type": "boolean"},
        "filesIndexed": {"type": "integer"}
      }
    },
    handler = handler
  )

proc createGetIndexStatsTool(indexPath: string): Tool =
  proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    # For now, return mock stats
    # TODO: Integrate actual srcidx stats logic
    return %*{
      "indexPath": indexPath,
      "backend": "embedded-srcidx",
      "totalDocuments": 0,
      "totalTerms": 0,
      "indexSize": "0 bytes",
      "lastUpdated": "not built",
      "note": "Embedded srcidx integration - stats logic not yet implemented"
    }
  
  return newTool(
    name = "get_code_index_stats", 
    description = "Get detailed statistics about the embedded srcidx code index",
    input = %*{
      "type": "object",
      "properties": {},
      "additionalProperties": false
    },
    output = %*{
      "type": "object",
      "properties": {
        "indexPath": {"type": "string"},
        "backend": {"type": "string"},
        "totalDocuments": {"type": "integer"},
        "totalTerms": {"type": "integer"},
        "indexSize": {"type": "string"},
        "lastUpdated": {"type": "string"}
      }
    },
    handler = handler
  )

# =============================================================================
# REGISTRY CREATION
# =============================================================================

proc createSrcidxToolRegistry*(indexPath: string = "."): ToolRegistry =
  ## Creates a tool registry with srcidx tools for embedded use
  let registry = newToolRegistry()
  
  # Add srcidx tools (with code-specific naming)
  registry.registerTool(createSearchCodeTool(indexPath))
  registry.registerTool(createRebuildIndexTool(indexPath))
  registry.registerTool(createGetIndexStatsTool(indexPath))
  
  return registry