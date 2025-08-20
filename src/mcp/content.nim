##[
  Content Namespace - Brain Access Tools
  
  Type-safe CRUD operations for content pack data using sugar templates.
  Includes main content namespace plus subtype namespaces for agent, scenario,
  expertise, theme, and vocab resources.
]##

import asyncdispatch, json, options, strutils, strformat
import ia
import ../brain/[brain, factory]
import sugar

# Resource URI utilities for content
proc toContentResourceUri*(contentType, packId, itemId: string): string =
  ## Convert content data to resource URI: content_type://pack_id/item_id
  fmt"{contentType}://{packId}/{itemId}"

proc fromContentResourceUri*(uri: string): tuple[contentType, packId, itemId: string] =
  ## Parse content resource URI back to components
  let parts = uri.split("://")
  if parts.len != 2:
    raise newException(ValueError, "Invalid resource URI format: " & uri)
  
  let contentType = parts[0]
  let pathParts = parts[1].split("/")
  if pathParts.len != 2:
    raise newException(ValueError, "Invalid resource URI path: " & parts[1])
  
  result = (contentType, pathParts[0], pathParts[1])

# Content types for our type-safe API
type
  ContentSearchParams* = object
    query* {.iaDesc("Search query text to match against content titles and text").}: Option[string]
    pack* {.iaDesc("Optional pack ID to filter results (e.g. \"shoggoths-team\")").}: Option[string]
    content_type* {.iaDesc("Optional content type filter (e.g. \"agent\", \"scenario\", \"expertise\")").}: Option[string]
    limit* {.iaDesc("Maximum number of results to return (default: 20)").}: Option[int]
  
  ContentSearchResult* = object
    results* {.iaDesc("Array of matching content items").}: seq[ContentItem]
    total* {.iaDesc("Total number of results found").}: int
  
  ContentItem* = object
    content_id* {.iaDesc("Unique identifier for this content item").}: string
    pack_id* {.iaDesc("ID of the pack containing this content").}: string
    content_type* {.iaDesc("Type of content (agent, scenario, expertise, theme, vocab)").}: string
    title* {.iaDesc("Display title of the content").}: string
    summary* {.iaDesc("Brief summary or snippet from FTS results").}: Option[string]
    uri* {.iaDesc("Resource URI in format: content_type://pack_id/item_id").}: string
  
  ContentByIdParams* = object
    content_id* {.iaDesc("The unique content ID to retrieve").}: string
  
  ContentFullData* = object
    content_id* {.iaDesc("Unique identifier for this content").}: string
    pack_id* {.iaDesc("ID of the pack containing this content").}: string
    content_type* {.iaDesc("Type of content (agent, scenario, expertise, theme, vocab)").}: string
    title* {.iaDesc("Display title of the content").}: string
    content* {.iaDesc("Full content text (markdown for agents, JSON for themes/vocabs)").}: string
    metadata* {.iaDesc("Additional metadata and structured data").}: JsonNode
    uri* {.iaDesc("Resource URI in format: content_type://pack_id/item_id").}: string

# Brain operation implementations
proc searchContentImpl(params: ContentSearchParams): Future[ContentSearchResult] {.async.} =
  let brainInstance = await createBrain()
  
  # Build search parameters
  let query = if params.query.isSome: params.query.get else: ""
  let contentTypes = if params.content_type.isSome: @[params.content_type.get] else: @[]
  let limit = if params.limit.isSome: params.limit.get else: 20
  
  # Call brain search - this should return FTS snippets in summary
  let brainResults = await brainInstance.searchContent(query, contentTypes, limit)
  
  # Convert brain results to our API format
  var results: seq[ContentItem] = @[]
  for content in brainResults:
    let parsed = parseContentId(content.contentId)
    results.add(ContentItem(
      content_id: content.itemId,
      pack_id: parsed.packId,
      content_type: content.contentType,
      title: content.title,
      # Brain should provide FTS snippet here, fallback to truncation for now
      summary: if content.contentText.len > 200: 
        some(content.contentText[0..199] & "...")
      else: 
        some(content.contentText),
      uri: toContentResourceUri(content.contentType, parsed.packId, content.itemId)
    ))
  
  ContentSearchResult(
    results: results,
    total: results.len
  )

proc getContentImpl(params: ContentByIdParams): Future[ContentFullData] {.async.} =
  let brainInstance = await createBrain()
  let contentId = contentId(params.content_id)
  let contentOpt = await brainInstance.getContent(contentId)
  
  if contentOpt.isNone:
    raise newException(ValueError, "Content not found: " & params.content_id)
  
  let content = contentOpt.get()
  let parsed = parseContentId(content.contentId)
  
  ContentFullData(
    content_id: content.itemId,
    pack_id: parsed.packId,
    content_type: content.contentType,
    title: content.title,
    content: content.contentText,
    metadata: content.metadata,
    uri: toContentResourceUri(content.contentType, parsed.packId, content.itemId)
  )

proc createContentImpl(params: ContentFullData): Future[ContentItem] {.async.} =
  # TODO: Implement content creation via brain API
  raise newException(ValueError, "Content creation not yet implemented")

proc updateContentImpl(params: ContentFullData): Future[ContentItem] {.async.} =
  # TODO: Implement content updates via brain API  
  raise newException(ValueError, "Content updates not yet implemented")

proc deleteContentImpl(params: ContentByIdParams): Future[bool] {.async.} =
  # TODO: Implement content deletion via brain API
  raise newException(ValueError, "Content deletion not yet implemented")

proc listContentImpl(): Future[ContentSearchResult] {.async.} =
  # List all content by doing an empty search
  let params = ContentSearchParams(query: none(string), pack: none(string), 
                                  content_type: none(string), limit: some(100))
  await searchContentImpl(params)

# Subtype-specific search implementations
proc searchAgentsImpl(params: ContentSearchParams): Future[ContentSearchResult] {.async.} =
  # Force content_type to "agent"
  var agentParams = params
  agentParams.content_type = some("agent")
  await searchContentImpl(agentParams)

proc searchScenariosImpl(params: ContentSearchParams): Future[ContentSearchResult] {.async.} =
  # Force content_type to "scenario"
  var scenarioParams = params
  scenarioParams.content_type = some("scenario")
  await searchContentImpl(scenarioParams)

proc searchExpertiseImpl(params: ContentSearchParams): Future[ContentSearchResult] {.async.} =
  # Force content_type to "expertise"
  var expertiseParams = params
  expertiseParams.content_type = some("expertise")
  await searchContentImpl(expertiseParams)

proc searchThemesImpl(params: ContentSearchParams): Future[ContentSearchResult] {.async.} =
  # Force content_type to "theme"
  var themeParams = params
  themeParams.content_type = some("theme")
  await searchContentImpl(themeParams)

proc searchVocabsImpl(params: ContentSearchParams): Future[ContentSearchResult] {.async.} =
  # Force content_type to "vocab"
  var vocabParams = params
  vocabParams.content_type = some("vocab")
  await searchContentImpl(vocabParams)

proc setup*(server: McpServer): Future[void] {.async.} =
  ## Set up content namespace with full CRUD tools and subtype namespaces
  echo "🎭 Setting up content namespace..."
  
  # Main content namespace with full CRUD
  server.namespace "content":
    contentCrudTools(server, "content", 
                    ContentSearchParams, ContentSearchResult, ContentItem, ContentByIdParams, ContentFullData)
  
  # Subtype namespaces with specialized search
  searchTool(server, "agent_search", "Search agent dossiers and personalities",
            ContentSearchParams, ContentSearchResult, searchAgentsImpl)
  
  searchTool(server, "scenario_search", "Search interaction scenarios",
            ContentSearchParams, ContentSearchResult, searchScenariosImpl)
  
  searchTool(server, "expertise_search", "Search technical expertise content",
            ContentSearchParams, ContentSearchResult, searchExpertiseImpl)
  
  searchTool(server, "theme_search", "Search theme and styling content",
            ContentSearchParams, ContentSearchResult, searchThemesImpl)
  
  searchTool(server, "vocab_search", "Search vocabulary and terminology",
            ContentSearchParams, ContentSearchResult, searchVocabsImpl)

  echo "✨ Content namespace ready!"