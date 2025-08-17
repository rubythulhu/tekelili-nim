##[
  Search Tools - Cross-Collection Search
  
  Tools for searching across all brain collections simultaneously.
  These are the magic tools that find information anywhere in the brain.
]##

import asyncdispatch, json, strutils, options, sequtils, times, algorithm
import ia
import brain
import ../../brain/brain

# Combined search result type
type
  SearchResult* = object
    id*: string
    title*: string
    content*: string
    resultType*: string  # "content", "knowledge", "development"
    subType*: string     # "agent", "note", "accomplishment", etc.
    relevance*: float
    createdAt*: DateTime
    metadata*: JsonNode

proc contentToSearchResult(content: Content): SearchResult =
  SearchResult(
    id: $content.contentId,
    title: content.title,
    content: content.contentText,
    resultType: "content",
    subType: content.contentType,
    relevance: 1.0,
    createdAt: content.createdAt,
    metadata: content.metadata
  )

proc knowledgeToSearchResult(knowledge: Knowledge): SearchResult =
  SearchResult(
    id: $knowledge.knowledgeId,
    title: knowledge.title,
    content: knowledge.contentMarkdown,
    resultType: "knowledge",
    subType: knowledge.knowledgeType,
    relevance: 1.0,
    createdAt: knowledge.createdAt,
    metadata: knowledge.metadata
  )

proc developmentToSearchResult(development: Development): SearchResult =
  SearchResult(
    id: $development.developmentId,
    title: development.title,
    content: development.description,
    resultType: "development",
    subType: $development.developmentType,
    relevance: 1.0,
    createdAt: development.createdAt,
    metadata: development.metadata
  )

# Setup search tools
proc setupSearchTools*(sv: McpServer): Future[void] {.async.} =
  ## Set up cross-collection search tools
  
  sv.tool "search_all", "Search across all brain collections":
    try:
      let brain = await getBrainInstance()
      let query = args["query"].getStr()
      let limit = args.getOptionalInt("limit").get(20)
      let perCollection = limit div 3  # Split across three collections
      
      # Search all collections in parallel
      let contentFuture = brain.searchContent(query, @[], perCollection)
      let knowledgeFuture = brain.searchKnowledge(query, none(AgentId), @[], @[ksActive], perCollection)
      let developmentFuture = brain.searchDevelopments(query, none(AgentId), @[], perCollection)
      
      let contentResults = await contentFuture
      let knowledgeResults = await knowledgeFuture
      let developmentResults = await developmentFuture
      
      # Convert to unified search results
      var allResults: seq[SearchResult] = @[]
      allResults.add(contentResults.map(contentToSearchResult))
      allResults.add(knowledgeResults.map(knowledgeToSearchResult))
      allResults.add(developmentResults.map(developmentToSearchResult))
      
      # Sort by creation date, newest first
      allResults.sort(proc(a, b: SearchResult): int = 
        cmp(b.createdAt.toTime().toUnix(), a.createdAt.toTime().toUnix())
      )
      
      # Limit final results
      let finalResults = allResults[0..<min(allResults.len, limit)]
      
      return successResponse("Search completed", %*{
        "results": finalResults,
        "total_found": allResults.len,
        "collections_searched": ["content", "knowledge", "development"]
      })
    except Exception as e:
      return errorResponse("Failed to search all: " & e.msg)
  
  sv.tool "search_recent", "Search recent activity across all collections":
    try:
      let brain = await getBrainInstance()
      let hours = args.getOptionalInt("hours").get(24)
      let query = args.getOptionalString("query").get("")
      let limit = args.getOptionalInt("limit").get(20)
      
      # Calculate cutoff time
      let cutoffTime = now() - hours.hours
      
      # Search all collections
      let perCollection = limit div 3
      let contentResults = await brain.searchContent(query, @[], perCollection)
      let knowledgeResults = await brain.searchKnowledge(query, none(AgentId), @[], @[ksActive], perCollection)
      let developmentResults = await brain.searchDevelopments(query, none(AgentId), @[], perCollection)
      
      # Convert and filter by time
      var allResults: seq[SearchResult] = @[]
      
      for content in contentResults:
        if content.createdAt >= cutoffTime:
          allResults.add(contentToSearchResult(content))
      
      for knowledge in knowledgeResults:
        if knowledge.createdAt >= cutoffTime:
          allResults.add(knowledgeToSearchResult(knowledge))
      
      for development in developmentResults:
        if development.createdAt >= cutoffTime:
          allResults.add(developmentToSearchResult(development))
      
      # Sort by creation date, newest first
      allResults.sort(proc(a, b: SearchResult): int = 
        cmp(b.createdAt.toTime().toUnix(), a.createdAt.toTime().toUnix())
      )
      
      let finalResults = allResults[0..<min(allResults.len, limit)]
      
      return successResponse("Recent search completed", %*{
        "results": finalResults,
        "hours_searched": hours,
        "cutoff_time": $cutoffTime
      })
    except Exception as e:
      return errorResponse("Failed to search recent: " & e.msg)
  
  sv.tool "search_by_agent", "Search everything related to a specific agent":
    try:
      let brain = await getBrainInstance()
      let agentId = agentId(args["agent_id"].getStr())
      let query = args.getOptionalString("query").get("")
      let limit = args.getOptionalInt("limit").get(20)
      
      let perCollection = limit div 2  # Content and developments won't have agent filter
      
      # Search with agent filter where applicable
      let knowledgeResults = await brain.searchKnowledge(query, some(agentId), @[], @[ksActive], limit)
      let developmentResults = await brain.searchDevelopments(query, some(agentId), @[], limit)
      
      # For content, search for the agent by name
      let agentInfo = await brain.getAgentByAgentId(agentId)
      var contentResults: seq[Content] = @[]
      if agentInfo.isSome:
        let agentName = agentInfo.get().name
        contentResults = await brain.searchContent(agentName & " " & query, @["agent"], perCollection)
      
      # Convert to unified results
      var allResults: seq[SearchResult] = @[]
      allResults.add(contentResults.map(contentToSearchResult))
      allResults.add(knowledgeResults.map(knowledgeToSearchResult))
      allResults.add(developmentResults.map(developmentToSearchResult))
      
      # Sort by creation date, newest first
      allResults.sort(proc(a, b: SearchResult): int = 
        cmp(b.createdAt.toTime().toUnix(), a.createdAt.toTime().toUnix())
      )
      
      let finalResults = allResults[0..<min(allResults.len, limit)]
      
      return successResponse("Agent search completed", %*{
        "results": finalResults,
        "agent_id": $agentId,
        "total_found": allResults.len
      })
    except Exception as e:
      return errorResponse("Failed to search by agent: " & e.msg)
  
  sv.tool "get_statistics", "Get statistics about brain contents":
    try:
      let brain = await getBrainInstance()
      
      # Get counts from each collection
      let contentPacks = await brain.listContentPacks()
      let recentContent = await brain.searchContent("", @[], 1000)  # Get many to count
      let recentKnowledge = await brain.searchKnowledge("", none(AgentId), @[], @[ksActive], 1000)
      let recentDevelopments = await brain.searchDevelopments("", none(AgentId), @[], 1000)
      
      # Count by type
      var contentByType = newJObject()
      for content in recentContent:
        let contentType = content.contentType
        if not contentByType.hasKey(contentType):
          contentByType[contentType] = %0
        contentByType[contentType] = %(contentByType[contentType].getInt() + 1)
      
      var knowledgeByType = newJObject()
      for knowledge in recentKnowledge:
        let knowledgeType = knowledge.knowledgeType
        if not knowledgeByType.hasKey(knowledgeType):
          knowledgeByType[knowledgeType] = %0
        knowledgeByType[knowledgeType] = %(knowledgeByType[knowledgeType].getInt() + 1)
      
      var developmentByType = newJObject()
      for development in recentDevelopments:
        let devType = $development.developmentType
        if not developmentByType.hasKey(devType):
          developmentByType[devType] = %0
        developmentByType[devType] = %(developmentByType[devType].getInt() + 1)
      
      let stats = %*{
        "content_packs": contentPacks.len,
        "total_content": recentContent.len,
        "total_knowledge": recentKnowledge.len,
        "total_developments": recentDevelopments.len,
        "content_by_type": contentByType,
        "knowledge_by_type": knowledgeByType,
        "development_by_type": developmentByType,
        "generated_at": $now()
      }
      
      return successResponse("Statistics generated", stats)
    except Exception as e:
      return errorResponse("Failed to get statistics: " & e.msg)
  
  echo "🔍 Search tools registered successfully"