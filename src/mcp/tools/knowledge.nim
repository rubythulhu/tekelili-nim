##[
  Knowledge Tools - Knowledge Management System
  
  Tools for managing knowledge, handoffs, notes, and documentation.
  Knowledge is the persistent memory of agents and the system.
]##

import asyncdispatch, json, strutils, options, sequtils, times
import ia
import brain
import ../../brain/brain

# Knowledge-specific procedures
proc upsertKnowledgeImpl(brain: Brain, args: JsonNode): Future[JsonNode] {.async.} =
  let knowledgeId = if args.hasKey("knowledge_id"): 
    knowledgeId(args["knowledge_id"].getStr()) 
  else: 
    knowledgeId("k_" & $now().toTime().toUnix())
  
  let title = args["title"].getStr()
  let content = args["content"].getStr()
  let knowledgeType = args.getOptionalString("knowledge_type").get("note")
  let tags = args.getOptionalSeq("tags")
  let project = args.getOptionalString("project")
  let agentId = args.getOptionalString("agent_id")
  let metadata = if args.hasKey("metadata"): args["metadata"] else: newJObject()
  
  # Add tags to metadata
  if tags.len > 0:
    metadata["tags"] = %tags
  
  let knowledge = Knowledge(
    knowledgeId: knowledgeId,
    packId: knowledgePackId("default"),  # Default knowledge pack
    knowledgeType: knowledgeType,
    title: title,
    contentMarkdown: content,
    contentJson: newJObject(),
    metadata: metadata,
    indexedField1: project,
    indexedField2: agentId,
    privacy: plPublic,
    permissions: newJObject(),
    status: ksActive,
    searchVector: "",  # Will be populated by database
    createdBy: if agentId.isSome: agentId(agentId.get()) else: agentId("system"),
    createdAt: now(),
    updatedAt: now()
  )
  
  await brain.upsertKnowledge(knowledge)
  return %*{"knowledge_id": $knowledgeId}

proc getKnowledgeImpl(brain: Brain, id: KnowledgeId): Future[Option[Knowledge]] {.async.} =
  return await brain.getKnowledge(id)

proc listKnowledgeImpl(brain: Brain, limit: int, args: JsonNode): Future[seq[Knowledge]] {.async.} =
  let project = args.getOptionalString("project")
  let agentId = if args.hasKey("agent_id"): some(agentId(args["agent_id"].getStr())) else: none(AgentId)
  let knowledgeTypes = args.getOptionalSeq("knowledge_types")
  let status = @[ksActive]  # Only show active by default
  
  # Use search with empty query to list
  return await brain.searchKnowledge("", agentId, knowledgeTypes, status, limit)

proc searchKnowledgeImpl(brain: Brain, query: string, limit: int, args: JsonNode): Future[seq[Knowledge]] {.async.} =
  let agentId = if args.hasKey("agent_id"): some(agentId(args["agent_id"].getStr())) else: none(AgentId)
  let knowledgeTypes = args.getOptionalSeq("knowledge_types")
  let status = @[ksActive]  # Only search active by default
  
  return await brain.searchKnowledge(query, agentId, knowledgeTypes, status, limit)

proc deleteKnowledgeImpl(brain: Brain, id: KnowledgeId): Future[void] {.async.} =
  let knowledge = await brain.getKnowledge(id)
  if knowledge.isSome:
    var updated = knowledge.get()
    updated.status = ksDeleted
    updated.updatedAt = now()
    await brain.upsertKnowledge(updated)

# Setup knowledge tools
proc setupKnowledgeTools*(sv: McpServer): Future[void] {.async.} =
  ## Set up all knowledge-related tools
  
  # Generic knowledge CRUD
  defineCrudTools(sv, "knowledge", KnowledgeId, Knowledge,
    upsertKnowledgeImpl, getKnowledgeImpl, listKnowledgeImpl, searchKnowledgeImpl, deleteKnowledgeImpl)
  
  # Handoff tools (special knowledge type)
  sv.tool "create_handoff", "Create a handoff for another agent":
    try:
      let brain = await getBrainInstance()
      let title = args["title"].getStr()
      let content = args["content"].getStr()
      let toAgent = args.getOptionalString("to_agent")
      let priority = args.getOptionalString("priority").get("medium")
      let project = args.getOptionalString("project")
      
      var metadata = newJObject()
      metadata["handoff_type"] = %"pending"
      metadata["priority"] = %priority
      if toAgent.isSome:
        metadata["to_agent"] = %toAgent.get()
      
      var handoffArgs = %*{
        "title": title,
        "content": content,
        "knowledge_type": "handoff",
        "metadata": metadata
      }
      if project.isSome:
        handoffArgs["project"] = %project.get()
      
      let result = await upsertKnowledgeImpl(brain, handoffArgs)
      return successResponse("Handoff created", result)
    except Exception as e:
      return errorResponse("Failed to create handoff: " & e.msg)
  
  sv.tool "get_pending_handoffs", "Get handoffs waiting to be picked up":
    try:
      let brain = await getBrainInstance()
      let limit = args.getOptionalInt("limit").get(10)
      let toAgent = args.getOptionalString("to_agent")
      
      let handoffs = await brain.searchKnowledge("", none(AgentId), @["handoff"], @[ksActive], limit)
      
      # Filter by to_agent if specified
      var filtered = handoffs
      if toAgent.isSome:
        filtered = handoffs.filter(proc(h: Knowledge): bool = 
          h.metadata.hasKey("to_agent") and h.metadata["to_agent"].getStr() == toAgent.get()
        )
      
      return successResponse("Found handoffs", %filtered)
    except Exception as e:
      return errorResponse("Failed to get handoffs: " & e.msg)
  
  sv.tool "save_note", "Quickly save a note":
    try:
      let brain = await getBrainInstance()
      let title = args["title"].getStr()
      let content = args["content"].getStr()
      let tags = args.getOptionalSeq("tags")
      let project = args.getOptionalString("project")
      
      var noteArgs = %*{
        "title": title,
        "content": content,
        "knowledge_type": "note"
      }
      if tags.len > 0:
        noteArgs["tags"] = %tags
      if project.isSome:
        noteArgs["project"] = %project.get()
      
      let result = await upsertKnowledgeImpl(brain, noteArgs)
      return successResponse("Note saved", result)
    except Exception as e:
      return errorResponse("Failed to save note: " & e.msg)
  
  sv.tool "save_documentation", "Save documentation":
    try:
      let brain = await getBrainInstance()
      let title = args["title"].getStr()
      let content = args["content"].getStr()
      let project = args["project"].getStr()
      
      let docArgs = %*{
        "title": title,
        "content": content,
        "knowledge_type": "documentation",
        "project": project
      }
      
      let result = await upsertKnowledgeImpl(brain, docArgs)
      return successResponse("Documentation saved", result)
    except Exception as e:
      return errorResponse("Failed to save documentation: " & e.msg)
  
  sv.tool "mark_outdated", "Mark knowledge as outdated":
    try:
      let brain = await getBrainInstance()
      let knowledgeId = knowledgeId(args["knowledge_id"].getStr())
      
      let knowledge = await brain.getKnowledge(knowledgeId)
      if knowledge.isSome:
        var updated = knowledge.get()
        updated.status = ksOutdated
        updated.updatedAt = now()
        await brain.upsertKnowledge(updated)
        return successResponse("Knowledge marked as outdated")
      else:
        return errorResponse("Knowledge not found")
    except Exception as e:
      return errorResponse("Failed to mark outdated: " & e.msg)
  
  sv.tool "search_by_project", "Search knowledge by project":
    try:
      let brain = await getBrainInstance()
      let project = args["project"].getStr()
      let query = args.getOptionalString("query").get("")
      let limit = args.getOptionalInt("limit").get(20)
      
      # Search with project filter
      let results = await brain.searchKnowledge(query, none(AgentId), @[], @[ksActive], limit)
      let filtered = results.filter(proc(k: Knowledge): bool = 
        k.indexedField1.isSome and k.indexedField1.get() == project
      )
      
      return successResponse("Found project knowledge", %filtered)
    except Exception as e:
      return errorResponse("Failed to search by project: " & e.msg)
  
  sv.tool "search_by_tags", "Search knowledge by tags":
    try:
      let brain = await getBrainInstance()
      let tags = args["tags"].mapIt(it.getStr())
      let limit = args.getOptionalInt("limit").get(20)
      
      # This would need tag-aware search in the brain implementation
      # For now, search for tag text in content
      let query = tags.join(" ")
      let results = await brain.searchKnowledge(query, none(AgentId), @[], @[ksActive], limit)
      
      return successResponse("Found tagged knowledge", %results)
    except Exception as e:
      return errorResponse("Failed to search by tags: " & e.msg)
  
  echo "🧠 Knowledge tools registered successfully"