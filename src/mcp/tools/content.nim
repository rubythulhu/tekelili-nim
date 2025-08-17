##[
  Content Tools - Content Pack Management
  
  Tools for managing content packs and their contents:
  agents, scenarios, themes, vocabs, expertises.
]##

import asyncdispatch, json, strutils, options, sequtils, times
import ia
import brain
import ../../brain/brain as brainModule

# Specific procedures for content operations
proc upsertContentImpl(brain: Brain, args: JsonNode): Future[JsonNode] {.async.} =
  let contentId = contentId(args["content_id"].getStr())
  let packId = packId(args["pack_id"].getStr())
  let contentType = args["content_type"].getStr()
  let itemId = args["item_id"].getStr()
  let title = args["title"].getStr()
  let contentText = args.getOptionalString("content_text").get("")
  let contentJson = if args.hasKey("content_json"): args["content_json"] else: newJObject()
  let metadata = if args.hasKey("metadata"): args["metadata"] else: newJObject()
  let status = args.getOptionalString("status").get("active")
  
  let content = brainModule.Content(
    contentId: contentId,
    packId: packId,
    contentType: contentType,
    itemId: itemId,
    title: title,
    contentText: contentText,
    contentJson: contentJson,
    metadata: metadata,
    status: status,
    createdAt: now(),
    updatedAt: now()
  )
  
  await brain.upsertContent(content)
  return %*{"content_id": $contentId}

proc getContentImpl(brain: Brain, id: ContentId): Future[Option[brainModule.Content]] {.async.} =
  return await brain.getContent(id)

proc listContentImpl(brain: Brain, limit: int, args: JsonNode): Future[seq[brainModule.Content]] {.async.} =
  let packId = args.getOptionalString("pack_id")
  let contentTypes = args.getOptionalSeq("content_types")
  
  if packId.isSome:
    # Get content by pack
    return await brain.searchContent("", contentTypes, limit)
  else:
    # For now, use search with empty query to list all
    return await brain.searchContent("", contentTypes, limit)

proc searchContentImpl(brain: Brain, query: string, limit: int, args: JsonNode): Future[seq[brainModule.Content]] {.async.} =
  let contentTypes = args.getOptionalSeq("content_types")
  return await brain.searchContent(query, contentTypes, limit)

proc deleteContentImpl(brain: Brain, id: ContentId): Future[void] {.async.} =
  # For content, we might want to mark as inactive rather than delete
  let content = await brain.getContent(id)
  if content.isSome:
    var updated = content.get()
    updated.status = "inactive"
    updated.updatedAt = now()
    await brain.upsertContent(updated)

# Agent-specific procedures
proc upsertAgentImpl(brain: Brain, args: JsonNode): Future[JsonNode] {.async.} =
  let agentId = agentId(args["agent_id"].getStr())
  let packId = packId(args["pack_id"].getStr())
  let name = args["name"].getStr()
  let content = args["content"].getStr()
  let status = args.getOptionalString("status").get("available")
  let shortName = args.getOptionalString("short_name")
  
  let agent = Agent(
    contentId: makeContentId(packId, "agent", $agentId),
    agentId: agentId,
    packId: packId,
    name: name,
    shortName: shortName,
    content: content,
    status: status
  )
  
  await brain.upsertAgent(agent)
  return %*{"agent_id": $agentId}

proc getAgentImpl(brain: Brain, id: AgentId): Future[Option[Agent]] {.async.} =
  return await brain.getAgentByAgentId(id)

proc listAgentsImpl(brain: Brain, limit: int, args: JsonNode): Future[seq[Agent]] {.async.} =
  let packIdOpt = if args.hasKey("pack_id"): some(packId(args["pack_id"].getStr())) else: none(PackId)
  return await brain.listAgents(packIdOpt)

proc searchAgentsImpl(brain: Brain, query: string, limit: int, args: JsonNode): Future[seq[Agent]] {.async.} =
  # Use content search then convert to agents
  let content = await brain.searchContent(query, @["agent"], limit)
  return content.map(proc(c: brainModule.Content): Agent = c.toAgent())

proc deleteAgentImpl(brain: Brain, id: AgentId): Future[void] {.async.} =
  let agent = await brain.getAgentByAgentId(id)
  if agent.isSome:
    var updated = agent.get()
    updated.status = "retired"
    await brain.upsertAgent(updated)

# Setup content tools
proc setupContentTools*(sv: McpServer): Future[void] {.async.} =
  ## Set up all content-related tools
  
  # Generic content tools
  defineCrudTools(sv, "content", ContentId, brainModule.Content,
    upsertContentImpl, getContentImpl, listContentImpl, searchContentImpl, deleteContentImpl)
  
  # Agent-specific tools
  defineCrudTools(sv, "agent", AgentId, Agent, 
    upsertAgentImpl, getAgentImpl, listAgentsImpl, searchAgentsImpl, deleteAgentImpl)
  
  # Content pack tools
  sv.tool "list_content_packs", "List all content packs":
    try:
      let brain = await getBrainInstance()
      let packs = await brain.listContentPacks()
      return successResponse("Listed content packs", %packs)
    except Exception as e:
      return errorResponse("Failed to list content packs: " & e.msg)
  
  sv.tool "get_content_pack", "Get content pack by ID":
    try:
      let brain = await getBrainInstance()
      let packId = packId(args["pack_id"].getStr())
      let pack = await brain.getContentPack(packId)
      if pack.isSome:
        return successResponse("Found content pack", %pack.get())
      else:
        return errorResponse("Content pack not found")
    except Exception as e:
      return errorResponse("Failed to get content pack: " & e.msg)
  
  # Agent status tools
  sv.tool "search_agents_by_status", "Search agents by employment status":
    try:
      let brain = await getBrainInstance()
      let status = args["status"].getStr()
      let limit = args.getOptionalInt("limit").get(20)
      let agents = await brain.listAgents(none(PackId))
      let filtered = agents.filter(proc(a: Agent): bool = a.status == status)
      return successResponse("Found agents", %filtered[0..<min(filtered.len, limit)])
    except Exception as e:
      return errorResponse("Failed to search agents: " & e.msg)
  
  echo "📦 Content tools registered successfully"