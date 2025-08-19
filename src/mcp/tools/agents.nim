##[
  Agent Management Tools
  
  Clean, type-safe MCP tools for agent discovery and management.
]##

import asyncdispatch, json, strutils, tables
import ia  # This should now only export one Context type
import ../../brain/discovery

# Type definitions for agent tools
type
  ListAgentsParams = object
    pack: string
    limit: int

  AgentInfo = object
    agent_id: string
    content_id: string  
    pack_id: string
    name: string
    short_name: string
    pack_name: string
    file_path: string

  ListAgentsResponse = object
    agents: seq[AgentInfo]
    total_found: int
    pack_filter: string
    content_packs_scanned: int

  GetAgentParams = object
    agent_id: string

  AgentDetails = object
    agent_id: string
    content_id: string
    pack_id: string
    pack_name: string
    name: string
    short_name: string
    role: string
    traits: seq[string]
    content: string
    file_path: string
    metadata: JsonNode

  GetAgentResponse = object
    found: bool
    agent: AgentDetails
    error: string

  ContentPackInfo = object
    pack_id: string
    name: string
    summary_path: string
    base_path: string
    content_counts: JsonNode

  ListContentPacksResponse = object
    content_packs: seq[ContentPackInfo]
    total_packs: int
    scan_path: string

proc setupAgents*(sv: McpServer) =
  ## Register agent management tools
  
  sv.tool "list_agents", "List available agents from content packs":
    proc(ctx: Context, params: ListAgentsParams): ListAgentsResponse =
      let contentPath = "/Users/rubiana/work/mcp/tekelili/nim/content"
      let packFilter = params.pack
      let limit = if params.limit > 0: params.limit else: 50
      
      try:
        let packs = discoverContentPacks(contentPath)
        var agents: seq[AgentInfo]
        var count = 0
        
        for pack in packs:
          if packFilter != "" and pack.packId != packFilter:
            continue
            
          for agent in pack.agents:
            if count >= limit:
              break
              
            let agentName = if agent.metadata.hasKey("name"): agent.metadata["name"] else: agent.id.replace("-", " ")
            let shortName = if agent.metadata.hasKey("short_name"): agent.metadata["short_name"] else: ""
            
            agents.add(AgentInfo(
              agent_id: agent.id,
              content_id: agent.packId & ":" & agent.id,
              pack_id: agent.packId,
              name: agentName,
              short_name: shortName,
              pack_name: pack.name,
              file_path: agent.filePath
            ))
            count += 1
          
          if count >= limit:
            break
        
        return ListAgentsResponse(
          agents: agents,
          total_found: count,
          pack_filter: packFilter,
          content_packs_scanned: packs.len
        )
        
      except Exception as e:
        return ListAgentsResponse(
          agents: @[],
          total_found: 0,
          pack_filter: packFilter,
          content_packs_scanned: 0
        )

  sv.tool "get_agent", "Get detailed information about a specific agent":
    proc(ctx: Context, params: GetAgentParams): GetAgentResponse =
      let contentPath = "/Users/rubiana/work/mcp/tekelili/nim/content"
      let agentId = params.agent_id
      
      if agentId == "":
        return GetAgentResponse(
          found: false,
          error: "agent_id is required"
        )
      
      try:
        let packs = discoverContentPacks(contentPath)
        
        for pack in packs:
          for agent in pack.agents:
            if agent.id == agentId:
              # Extract traits from content
              var traits: seq[string]
              for line in agent.content.splitLines():
                let trimmed = line.strip()
                if trimmed.startsWith("- **") and trimmed.endsWith("**:"):
                  let trait = trimmed[4..^4] # Remove "- **" and "**:"
                  traits.add(trait)
              
              let agentName = if agent.metadata.hasKey("name"): agent.metadata["name"] else: agent.id.replace("-", " ")
              let shortName = if agent.metadata.hasKey("short_name"): agent.metadata["short_name"] else: ""
              let role = if agent.metadata.hasKey("role"): agent.metadata["role"] else: "Agent"
              
              return GetAgentResponse(
                found: true,
                agent: AgentDetails(
                  agent_id: agent.id,
                  content_id: agent.packId & ":" & agent.id,
                  pack_id: agent.packId,
                  pack_name: pack.name,
                  name: agentName,
                  short_name: shortName,
                  role: role,
                  traits: traits,
                  content: agent.content,
                  file_path: agent.filePath,
                  metadata: %agent.metadata
                ),
                error: ""
              )
        
        return GetAgentResponse(
          found: false,
          error: "Agent '" & agentId & "' not found"
        )
        
      except Exception as e:
        return GetAgentResponse(
          found: false,
          error: "Failed to retrieve agent: " & e.msg
        )

  sv.tool "list_content_packs", "List all available content packs":
    proc(ctx: Context): ListContentPacksResponse =
      let contentPath = "/Users/rubiana/work/mcp/tekelili/nim/content"
      
      try:
        let packs = discoverContentPacks(contentPath)
        var contentPacks: seq[ContentPackInfo]
        
        for pack in packs:
          contentPacks.add(ContentPackInfo(
            pack_id: pack.packId,
            name: pack.name,
            summary_path: pack.summaryPath,
            base_path: pack.basePath,
            content_counts: %*{
              "agents": pack.agents.len,
              "scenarios": pack.scenarios.len,
              "expertises": pack.expertises.len,
              "themes": pack.themes.len,
              "vocabs": pack.vocabs.len
            }
          ))
        
        return ListContentPacksResponse(
          content_packs: contentPacks,
          total_packs: packs.len,
          scan_path: contentPath
        )
        
      except Exception as e:
        return ListContentPacksResponse(
          content_packs: @[],
          total_packs: 0,
          scan_path: contentPath
        )