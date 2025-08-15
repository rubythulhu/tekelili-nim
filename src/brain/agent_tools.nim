## Agent Management MCP Tools
##
## MCP tools for discovering and retrieving content pack agents
## Provides interdimensional access to the agent archives

import std/[asyncdispatch, json, tables, strutils]
import mcp/protocol/mcp
import discovery

proc createListAgentsTool*(): Tool =
  ## List all available agents from content packs
  proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    let contentPath = "/Users/rubiana/work/mcp/tekelili/content"
    let packFilter = args{"pack"}.getStr("")
    let limit = args{"limit"}.getInt(50)
    
    try:
      let packs = discoverContentPacks(contentPath)
      var agents = newJArray()
      var count = 0
      
      for pack in packs:
        if packFilter != "" and pack.packId != packFilter:
          continue
          
        for agent in pack.agents:
          if count >= limit:
            break
            
          let agentObj = %*{
            "agent_id": agent.id,
            "content_id": agent.packId & ":" & agent.id,
            "pack_id": agent.packId,
            "name": agent.metadata.getOrDefault("name", agent.id.replace("-", " ").capitalizeAscii()),
            "short_name": agent.metadata.getOrDefault("short_name", ""),
            "pack_name": pack.name,
            "file_path": agent.filePath
          }
          
          agents.add(agentObj)
          count += 1
        
        if count >= limit:
          break
      
      return %*{
        "agents": agents,
        "total_found": count,
        "pack_filter": packFilter,
        "content_packs_scanned": packs.len
      }
      
    except Exception as e:
      return %*{
        "error": "Failed to discover agents: " & e.msg,
        "agents": newJArray(),
        "total_found": 0
      }
  
  return newTool(
    name = "list_agents",
    description = "List available agents from content packs",
    input = %*{
      "type": "object",
      "properties": {
        "pack": {
          "type": "string",
          "description": "Filter by specific pack ID (optional)",
          "default": ""
        },
        "limit": {
          "type": "integer", 
          "description": "Maximum number of agents to return",
          "default": 50,
          "minimum": 1,
          "maximum": 200
        }
      }
    },
    output = %*{
      "type": "object",
      "properties": {
        "agents": {
          "type": "array",
          "items": {
            "type": "object",
            "properties": {
              "agent_id": {"type": "string"},
              "content_id": {"type": "string"},
              "pack_id": {"type": "string"},
              "name": {"type": "string"},
              "short_name": {"type": "string"},
              "pack_name": {"type": "string"},
              "file_path": {"type": "string"}
            }
          }
        },
        "total_found": {"type": "integer"},
        "pack_filter": {"type": "string"},
        "content_packs_scanned": {"type": "integer"}
      }
    },
    handler = handler
  )

proc createGetAgentTool*(): Tool =
  ## Get detailed information about a specific agent
  proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    let contentPath = "/Users/rubiana/work/mcp/tekelili/content"
    let agentId = args["agent_id"].getStr()
    
    if agentId == "":
      return %*{
        "error": "agent_id is required",
        "found": false
      }
    
    try:
      let packs = discoverContentPacks(contentPath)
      
      for pack in packs:
        for agent in pack.agents:
          if agent.id == agentId:
            # Parse personality and traits from content if available
            var traits = newJArray()
            
            # Try to extract traits from content (look for bullet points)
            for line in agent.content.splitLines():
              let trimmed = line.strip()
              if trimmed.startsWith("- **") and trimmed.endsWith("**:"):
                let trait = trimmed[4..^4] # Remove "- **" and "**:"
                traits.add(%trait)
            
            return %*{
              "found": true,
              "agent": {
                "agent_id": agent.id,
                "content_id": agent.packId & ":" & agent.id,
                "pack_id": agent.packId,
                "pack_name": pack.name,
                "name": agent.metadata.getOrDefault("name", agent.id.replace("-", " ").capitalizeAscii()),
                "short_name": agent.metadata.getOrDefault("short_name", ""),
                "role": agent.metadata.getOrDefault("role", "Agent"),
                "traits": traits,
                "content": agent.content,
                "file_path": agent.filePath,
                "metadata": agent.metadata
              }
            }
      
      return %*{
        "error": "Agent '" & agentId & "' not found",
        "found": false,
        "searched_packs": packs.len
      }
      
    except Exception as e:
      return %*{
        "error": "Failed to retrieve agent: " & e.msg,
        "found": false
      }
  
  return newTool(
    name = "get_agent",
    description = "Get detailed information about a specific agent",
    input = %*{
      "type": "object",
      "properties": {
        "agent_id": {
          "type": "string",
          "description": "The agent ID to retrieve"
        }
      },
      "required": ["agent_id"]
    },
    output = %*{
      "type": "object",
      "properties": {
        "found": {"type": "boolean"},
        "agent": {
          "type": "object",
          "properties": {
            "agent_id": {"type": "string"},
            "content_id": {"type": "string"},
            "pack_id": {"type": "string"},
            "pack_name": {"type": "string"},
            "name": {"type": "string"}, 
            "short_name": {"type": "string"},
            "role": {"type": "string"},
            "traits": {"type": "array"},
            "content": {"type": "string"},
            "file_path": {"type": "string"},
            "metadata": {"type": "object"}
          }
        },
        "error": {"type": "string"}
      }
    },
    handler = handler
  )

proc createListContentPacksTool*(): Tool =
  ## List all available content packs with summary info
  proc handler(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
    let contentPath = "/Users/rubiana/work/mcp/tekelili/content"
    
    try:
      let packs = discoverContentPacks(contentPath)
      var packsArray = newJArray()
      
      for pack in packs:
        let packObj = %*{
          "pack_id": pack.packId,
          "name": pack.name,
          "summary_path": pack.summaryPath,
          "base_path": pack.basePath,
          "content_counts": {
            "agents": pack.agents.len,
            "scenarios": pack.scenarios.len,
            "expertises": pack.expertises.len,
            "themes": pack.themes.len,
            "vocabs": pack.vocabs.len
          }
        }
        
        packsArray.add(packObj)
      
      return %*{
        "content_packs": packsArray,
        "total_packs": packs.len,
        "scan_path": contentPath
      }
      
    except Exception as e:
      return %*{
        "error": "Failed to discover content packs: " & e.msg,
        "content_packs": newJArray(),
        "total_packs": 0
      }
  
  return newTool(
    name = "list_content_packs",
    description = "List all available content packs with summary information",
    input = %*{
      "type": "object",
      "properties": {},
      "additionalProperties": false
    },
    output = %*{
      "type": "object", 
      "properties": {
        "content_packs": {
          "type": "array",
          "items": {
            "type": "object",
            "properties": {
              "pack_id": {"type": "string"},
              "name": {"type": "string"},
              "summary_path": {"type": "string"},
              "base_path": {"type": "string"},
              "content_counts": {"type": "object"}
            }
          }
        },
        "total_packs": {"type": "integer"},
        "scan_path": {"type": "string"}
      }
    },
    handler = handler
  )

proc registerAgentTools*(registry: ToolRegistry) =
  ## Register all agent management tools with the given registry
  registry.registerTool(createListAgentsTool())
  registry.registerTool(createGetAgentTool())
  registry.registerTool(createListContentPacksTool())