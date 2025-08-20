##[
  Content Tools - Content Pack Management
  
  Clean, type-safe MCP tools for managing content packs and their contents:
  agents, scenarios, themes, vocabs, expertises.
]##

import json, strutils
import ia
import ../../brain/discovery

# Type definitions for content pack tools
type
  ListContentPacksParams = object
    pack_type: string
    limit: int

  ContentPackInfo = object
    pack_id: string
    name: string
    version: string
    description: string
    pack_type: string
    author: string
    content_counts: JsonNode
    base_path: string

  ListContentPacksResponse = object
    content_packs: seq[ContentPackInfo]
    total_packs: int
    scan_path: string

  GetContentPackParams = object
    pack_id: string

  GetContentPackResponse = object
    found: bool
    content_pack: ContentPackInfo
    error: string

proc setupContentTools*(sv: McpServer): Future[void] {.async.} =
  ## Register content pack management tools
  
  sv.tool "list_content_packs", "List all available content packs":
    proc(ctx: Context, params: ListContentPacksParams): ListContentPacksResponse =
      let contentPath = "/Users/rubiana/work/mcp/tekelili/nim/content"
      let limit = if params.limit > 0: params.limit else: 50
      
      try:
        let packs = discoverContentPacks(contentPath)
        var contentPacks: seq[ContentPackInfo]
        
        for pack in packs:
          # Create content counts
          let contentCounts = %*{
            "agents": pack.agents.len,
            "scenarios": pack.scenarios.len,
            "expertises": pack.expertises.len,
            "themes": pack.themes.len,
            "vocabs": pack.vocabs.len
          }
          
          let packInfo = ContentPackInfo(
            pack_id: pack.packId,
            name: pack.name,
            version: "",  # Not available in discovery
            description: pack.summary,
            pack_type: "mixed",  # Discovery packs contain multiple types
            author: "",  # Not available in discovery
            content_counts: contentCounts,
            base_path: pack.basePath
          )
          contentPacks.add(packInfo)
          
          if contentPacks.len >= limit:
            break
        
        return ListContentPacksResponse(
          content_packs: contentPacks,
          total_packs: contentPacks.len,
          scan_path: contentPath
        )
        
      except Exception as e:
        return ListContentPacksResponse(
          content_packs: @[],
          total_packs: 0,
          scan_path: contentPath
        )

  sv.tool "get_content_pack", "Get detailed information about a content pack":
    proc(ctx: Context, params: GetContentPackParams): GetContentPackResponse =
      let contentPath = "/Users/rubiana/work/mcp/tekelili/nim/content"
      
      try:
        let packs = discoverContentPacks(contentPath)
        
        for pack in packs:
          if pack.packId == params.pack_id:
            # Create content counts
            let contentCounts = %*{
              "agents": pack.agents.len,
              "scenarios": pack.scenarios.len,
              "expertises": pack.expertises.len,
              "themes": pack.themes.len,
              "vocabs": pack.vocabs.len
            }
            
            let packInfo = ContentPackInfo(
              pack_id: pack.packId,
              name: pack.name,
              version: "",  # Not available in discovery
              description: pack.summary,
              pack_type: "mixed",  # Discovery packs contain multiple types
              author: "",  # Not available in discovery
              content_counts: contentCounts,
              base_path: pack.basePath
            )
            
            return GetContentPackResponse(
              found: true,
              content_pack: packInfo,
              error: ""
            )
        
        return GetContentPackResponse(
          found: false,
          content_pack: ContentPackInfo(),
          error: "Content pack not found: " & params.pack_id
        )
        
      except Exception as e:
        return GetContentPackResponse(
          found: false,
          content_pack: ContentPackInfo(),
          error: "Failed to get content pack: " & e.msg
        )