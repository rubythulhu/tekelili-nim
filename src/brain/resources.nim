## MCP Resources for Tekelili Content
##
## Exposes all brain content through MCP resources with clean tekelili:// URIs

import std/[asyncdispatch, options, strutils, json, sequtils]
import ../brain/brain

type
  ResourceType* = enum
    rtPack = "pack"
    rtAgent = "agent" 
    rtScenario = "scenario"
    rtExpertise = "expertise"
    rtTheme = "theme"
    rtVocab = "vocab"

proc parseTekeliliUri*(uri: string): Option[tuple[resourceType: ResourceType, packId: string, itemId: string]] =
  ## Parse tekelili:// URIs into components
  ## Format: tekelili://type/pack-id[/item-id]
  if not uri.startsWith("tekelili://"):
    return none(tuple[resourceType: ResourceType, packId: string, itemId: string])
  
  let parts = uri[11..^1].split("/")  # Remove "tekelili://" prefix
  if parts.len < 2:
    return none(tuple[resourceType: ResourceType, packId: string, itemId: string])
  
  let resourceTypeStr = parts[0]
  let packId = parts[1]
  let itemId = if parts.len >= 3: parts[2] else: ""
  
  let resourceType = case resourceTypeStr:
    of "pack": rtPack
    of "agent": rtAgent
    of "scenario": rtScenario
    of "expertise": rtExpertise
    of "theme": rtTheme
    of "vocab": rtVocab
    else: return none(tuple[resourceType: ResourceType, packId: string, itemId: string])
  
  return some((resourceType, packId, itemId))

proc buildTekeliliUri*(resourceType: ResourceType, packId: string, itemId: string = ""): string =
  ## Build tekelili:// URI from components
  result = "tekelili://" & $resourceType & "/" & packId
  if itemId.len > 0:
    result.add("/" & itemId)

proc listAllResources*(brain: Brain): Future[seq[JsonNode]] {.async.} =
  ## List all available resources across all content types
  result = @[]
  
  # Get all content packs first
  let packs = await brain.listContentPacks()
  
  for pack in packs:
    # Add pack resource
    result.add(%*{
      "uri": buildTekeliliUri(rtPack, $pack.packId),
      "name": pack.name,
      "description": pack.description,
      "mimeType": "application/json"
    })
    
    # Get all content for this pack using search (use a word that should exist)
    let content = await brain.searchContent("greg", contentTypes = @[], limit = 1000)
    echo "Debug: Found ", content.len, " content items for pack ", pack.packId
    
    for item in content:
      # Only include content from this pack
      if $item.packId != $pack.packId:
        continue
      let resourceType = case item.contentType:
        of "agent": rtAgent
        of "scenario": rtScenario
        of "expertise": rtExpertise
        of "theme": rtTheme
        of "vocab": rtVocab
        else: continue  # Skip unknown types
      
      result.add(%*{
        "uri": buildTekeliliUri(resourceType, $pack.packId, item.itemId),
        "name": item.title,
        "description": "Content from " & pack.name & " pack",
        "mimeType": if item.contentText.len > 0: "text/markdown" else: "application/json"
      })

proc getResource*(brain: Brain, uri: string): Future[Option[JsonNode]] {.async.} =
  ## Get specific resource content by URI
  let parsed = parseTekeliliUri(uri)
  if parsed.isNone:
    return none(JsonNode)
  
  let (resourceType, packId, itemId) = parsed.get()
  
  case resourceType:
    of rtPack:
      # Return pack metadata
      let pack = await brain.getContentPack(packId(packId))
      if pack.isNone:
        return none(JsonNode)
      
      let p = pack.get()
      return some(%*{
        "pack_id": $p.packId,
        "name": p.name,
        "version": p.version,
        "description": p.description,
        "pack_type": p.packType,
        "author": p.author,
        "metadata": p.metadata,
        "created": $p.created,
        "updated": $p.updated
      })
    
    else:
      # Return specific content item
      if itemId.len == 0:
        return none(JsonNode)
      
      let contentId = packId & ":" & itemId
      echo "Debug: Looking for content_id: ", contentId
      let content = await brain.getContent(contentId(contentId))
      if content.isNone:
        echo "Debug: Content not found for: ", contentId
        return none(JsonNode)
      echo "Debug: Found content for: ", contentId
      
      let c = content.get()
      var result = %*{
        "content_id": $c.contentId,
        "pack_id": $c.packId,
        "content_type": c.contentType,
        "item_id": c.itemId,
        "title": c.title,
        "status": c.status,
        "metadata": c.metadata,
        "created_at": $c.createdAt,
        "updated_at": $c.updatedAt
      }
      
      # Add content based on type
      if c.contentText.len > 0:
        result["content_text"] = %c.contentText
      if c.contentJson != nil:
        result["content_json"] = c.contentJson
      
      return some(result)