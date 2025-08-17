##[
  Development Tools - Agent Growth and Achievement System
  
  Tools for tracking agent accomplishments, skills, accolades, and growth.
  This is how agents build their experience and capabilities over time.
]##

import asyncdispatch, json, strutils, options, sequtils, times
import ia
import brain
import ../../brain/brain

# Development-specific procedures
proc upsertDevelopmentImpl(brain: Brain, args: JsonNode): Future[JsonNode] {.async.} =
  let developmentId = if args.hasKey("development_id"): 
    developmentId(args["development_id"].getStr()) 
  else: 
    developmentId("d_" & $now().toTime().toUnix())
  
  let agentId = agentId(args["agent_id"].getStr())
  let developmentType = case args["development_type"].getStr():
    of "trait": dtTrait
    of "growth": dtGrowth
    of "accomplishment": dtAccomplishment
    of "accolade": dtAccolade
    of "award": dtAward
    of "milestone": dtMilestone
    of "skill": dtSkill
    of "reflection": dtReflection
    else: dtAccomplishment
  
  let title = args["title"].getStr()
  let description = args["description"].getStr()
  let authorAgent = args.getOptionalString("author_agent")
  let authorHuman = args.getOptionalString("author_human")
  let shiftId = args.getOptionalString("shift_id")
  let metadata = if args.hasKey("metadata"): args["metadata"] else: newJObject()
  
  let development = Development(
    developmentId: developmentId,
    agentId: agentId,
    developmentType: developmentType,
    authorHuman: authorHuman,
    authorAgent: if authorAgent.isSome: some(agentId(authorAgent.get())) else: none(AgentId),
    title: title,
    description: description,
    contentMarkdown: description,
    contentJson: newJObject(),
    metadata: metadata,
    shiftId: if shiftId.isSome: some(shiftId(shiftId.get())) else: none(ShiftId),
    searchVector: "",
    createdAt: now(),
    updatedAt: now()
  )
  
  await brain.upsertDevelopment(development)
  return %*{"development_id": $developmentId}

proc getDevelopmentImpl(brain: Brain, id: DevelopmentId): Future[Option[Development]] {.async.} =
  return await brain.getDevelopment(id)

proc listDevelopmentImpl(brain: Brain, limit: int, args: JsonNode): Future[seq[Development]] {.async.} =
  let agentId = if args.hasKey("agent_id"): some(agentId(args["agent_id"].getStr())) else: none(AgentId)
  let developmentTypes = args.getOptionalSeq("development_types").mapIt(
    case it:
    of "trait": dtTrait
    of "growth": dtGrowth
    of "accomplishment": dtAccomplishment
    of "accolade": dtAccolade
    of "award": dtAward
    of "milestone": dtMilestone
    of "skill": dtSkill
    of "reflection": dtReflection
    else: dtAccomplishment
  )
  
  return await brain.searchDevelopments("", agentId, developmentTypes, limit)

proc searchDevelopmentImpl(brain: Brain, query: string, limit: int, args: JsonNode): Future[seq[Development]] {.async.} =
  let agentId = if args.hasKey("agent_id"): some(agentId(args["agent_id"].getStr())) else: none(AgentId)
  let developmentTypes = args.getOptionalSeq("development_types").mapIt(
    case it:
    of "trait": dtTrait
    of "growth": dtGrowth
    of "accomplishment": dtAccomplishment
    of "accolade": dtAccolade
    of "award": dtAward
    of "milestone": dtMilestone
    of "skill": dtSkill
    of "reflection": dtReflection
    else: dtAccomplishment
  )
  
  return await brain.searchDevelopments(query, agentId, developmentTypes, limit)

proc deleteDevelopmentImpl(brain: Brain, id: DevelopmentId): Future[void] {.async.} =
  # For developments, we probably want to actually delete rather than soft delete
  # since these are more like immutable records
  # For now, we'll need to implement actual deletion in the brain interface
  raise newException(CatchableError, "Development deletion not yet implemented")

# Setup development tools
proc setupDevelopmentTools*(sv: McpServer): Future[void] {.async.} =
  ## Set up all development-related tools
  
  # Generic development CRUD
  defineCrudTools(sv, "development", DevelopmentId, Development,
    upsertDevelopmentImpl, getDevelopmentImpl, listDevelopmentImpl, searchDevelopmentImpl, deleteDevelopmentImpl)
  
  # Accomplishment tools (most common development type)
  discard sv.registerTool("record_accomplishment", "Record an accomplishment for an agent",
    newJObject(),  # TODO: Add schema
    proc(args: JsonNode): Future[JsonNode] {.async.} =
    try:
      let brain = await getBrainInstance()
      let agentId = args["agent_id"].getStr()
      let title = args["title"].getStr()
      let description = args["description"].getStr()
      let tags = args.getOptionalSeq("tags")
      
      var metadata = newJObject()
      if tags.len > 0:
        metadata["tags"] = %tags
      
      let accomplishmentArgs = %*{
        "agent_id": agentId,
        "development_type": "accomplishment",
        "title": title,
        "description": description,
        "metadata": metadata
      }
      
      let result = await upsertDevelopmentImpl(brain, accomplishmentArgs)
      return successResponse("Accomplishment recorded", result)
    except Exception as e:
      return errorResponse("Failed to record accomplishment: " & e.msg)
  )
  
  discard sv.registerTool("record_skill", "Record a skill acquisition",
    newJObject(),  # TODO: Add schema
    proc(args: JsonNode): Future[JsonNode] {.async.} =
    try:
      let brain = await getBrainInstance()
      let agentId = args["agent_id"].getStr()
      let skillName = args["skill_name"].getStr()
      let level = args.getOptionalString("level").get("beginner")
      
      let title = "Learned " & skillName
      let description = "Acquired " & level & " level proficiency in " & skillName
      
      var metadata = newJObject()
      metadata["skill_name"] = %skillName
      metadata["skill_level"] = %level
      
      let skillArgs = %*{
        "agent_id": agentId,
        "development_type": "skill",
        "title": title,
        "description": description,
        "metadata": metadata
      }
      
      let result = await upsertDevelopmentImpl(brain, skillArgs)
      return successResponse("Skill recorded", result)
    except Exception as e:
      return errorResponse("Failed to record skill: " & e.msg)
  
  sv.tool "give_accolade", "Give recognition to another agent":
    try:
      let brain = await getBrainInstance()
      let toAgent = args["to_agent"].getStr()
      let fromAgent = args.getOptionalString("from_agent")
      let title = args["title"].getStr()
      let description = args["description"].getStr()
      
      var metadata = newJObject()
      if fromAgent.isSome:
        metadata["from_agent"] = %fromAgent.get()
      
      let accoladeArgs = %*{
        "agent_id": toAgent,
        "development_type": "accolade",
        "title": title,
        "description": description,
        "metadata": metadata
      }
      if fromAgent.isSome:
        accoladeArgs["author_agent"] = %fromAgent.get()
      
      let result = await upsertDevelopmentImpl(brain, accoladeArgs)
      return successResponse("Accolade given", result)
    except Exception as e:
      return errorResponse("Failed to give accolade: " & e.msg)
  
  sv.tool "record_reflection", "Record a reflection or learning":
    try:
      let brain = await getBrainInstance()
      let agentId = args["agent_id"].getStr()
      let content = args["content"].getStr()
      let title = args.getOptionalString("title").get("Personal Reflection")
      
      let reflectionArgs = %*{
        "agent_id": agentId,
        "development_type": "reflection",
        "title": title,
        "description": content
      }
      
      let result = await upsertDevelopmentImpl(brain, reflectionArgs)
      return successResponse("Reflection recorded", result)
    except Exception as e:
      return errorResponse("Failed to record reflection: " & e.msg)
  
  sv.tool "get_agent_history", "Get complete development history for an agent":
    try:
      let brain = await getBrainInstance()
      let agentId = agentId(args["agent_id"].getStr())
      let limit = args.getOptionalInt("limit").get(50)
      
      let developments = await brain.searchDevelopments("", some(agentId), @[], limit)
      
      # Sort by creation date, newest first
      let sorted = developments.sortedByIt(-it.createdAt.toTime().toUnix())
      
      return successResponse("Found agent history", %sorted)
    except Exception as e:
      return errorResponse("Failed to get agent history: " & e.msg)
  
  sv.tool "get_growth_timeline", "Get agent growth over time":
    try:
      let brain = await getBrainInstance()
      let agentId = agentId(args["agent_id"].getStr())
      let fromDate = args.getOptionalString("from_date")
      let toDate = args.getOptionalString("to_date")
      
      let developments = await brain.searchDevelopments("", some(agentId), @[], 200)
      
      # Filter by date range if provided
      var filtered = developments
      # TODO: Implement date filtering when we have proper date parsing
      
      # Group by development type for timeline view
      var timeline = newJObject()
      for dev in filtered:
        let devType = $dev.developmentType
        if not timeline.hasKey(devType):
          timeline[devType] = newJArray()
        timeline[devType].add(%*{
          "id": $dev.developmentId,
          "title": dev.title,
          "description": dev.description,
          "created_at": $dev.createdAt
        })
      
      return successResponse("Growth timeline generated", timeline)
    except Exception as e:
      return errorResponse("Failed to get growth timeline: " & e.msg)
  
  sv.tool "get_skills_summary", "Get summary of agent's skills":
    try:
      let brain = await getBrainInstance()
      let agentId = agentId(args["agent_id"].getStr())
      
      let skills = await brain.searchDevelopments("", some(agentId), @[dtSkill], 100)
      
      var skillsSummary = newJArray()
      for skill in skills:
        let metadata = skill.metadata
        let skillName = if metadata.hasKey("skill_name"): metadata["skill_name"].getStr() else: skill.title
        let skillLevel = if metadata.hasKey("skill_level"): metadata["skill_level"].getStr() else: "unknown"
        
        skillsSummary.add(%*{
          "name": skillName,
          "level": skillLevel,
          "acquired": $skill.createdAt
        })
      
      return successResponse("Skills summary generated", skillsSummary)
    except Exception as e:
      return errorResponse("Failed to get skills summary: " & e.msg)
  
  echo "🌱 Development tools registered successfully"