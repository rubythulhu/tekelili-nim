## Content Pack Parser - Unified Architecture
##
## Converts discovered content packs into unified brain storage
## Uses new content_packs + content table structure

import std/[asyncdispatch, times, json, strutils, options, tables]
import brain, discovery, config

proc parseContentItemToContent(item: ContentItem, contentType: string): Content =
  ## Convert content item to unified Content record for brain storage
  let title = if item.metadata.hasKey("name"): item.metadata["name"]
             else: item.id.replace("-", " ").capitalizeAscii()
  
  let cid = makeContentId(packId(item.packId), contentType, item.id)
  
  # Create metadata JSON from item metadata table
  let metadata = newJObject()
  for key, value in item.metadata.pairs:
    if key != "name":  # name goes in title field
      metadata[key] = %value
  
  var contentText = ""
  var contentJson: JsonNode = nil
  var status = "active"
  
  # Handle content based on type
  case contentType:
  of "agent":
    contentText = item.content
    status = "available"  # default for agents
  of "scenario", "expertise":
    contentText = item.content
  of "theme", "vocab":
    contentJson = parseJson(item.content)
  else:
    contentText = item.content
  
  return Content(
    contentId: cid,
    packId: packId(item.packId),
    contentType: contentType,
    itemId: item.id,
    title: title,
    contentText: contentText,
    contentJson: contentJson,
    metadata: metadata,
    status: status
  )

proc parseContentPackToPack(pack: discovery.ContentPack): brain.ContentPack =
  ## Convert discovery ContentPack to brain ContentPack
  # Determine pack type from the content it contains
  var packType = "mixed"
  if pack.agents.len > 0: packType = "agents"
  elif pack.scenarios.len > 0: packType = "scenarios"
  elif pack.expertises.len > 0: packType = "expertises"
  elif pack.themes.len > 0: packType = "themes"
  elif pack.vocabs.len > 0: packType = "vocabs"
  
  let metadata = newJObject()
  metadata["agent_count"] = %pack.agents.len
  metadata["scenario_count"] = %pack.scenarios.len
  metadata["expertise_count"] = %pack.expertises.len
  metadata["theme_count"] = %pack.themes.len
  metadata["vocab_count"] = %pack.vocabs.len
  
  return brain.ContentPack(
    packId: packId(pack.packId),
    name: pack.name,
    version: "1.0.0",  # default version
    description: pack.summary,  # use summary as description
    packType: packType,
    author: "tekelili.mcp@gmail.com",  # default author
    metadata: metadata,
    created: now(),
    updated: now()
  )




proc populateBrainFromPack*(brain: Brain, pack: discovery.ContentPack): Future[void] {.async.} =
  ## Populate brain database with all content from a content pack using unified architecture
  echo "🔮 Loading content pack: ", pack.name
  
  # First, upsert the content pack itself
  let brainPack = parseContentPackToPack(pack)
  await brain.upsertContentPack(brainPack)
  echo "  📦 Content pack metadata stored"
  
  # Load agents as unified content
  for item in pack.agents:
    let content = parseContentItemToContent(item, "agent")
    await brain.upsertContent(content)
    echo "  🎭 ", content.title
  
  # Load scenarios as unified content
  for item in pack.scenarios:
    let content = parseContentItemToContent(item, "scenario")
    await brain.upsertContent(content)
    echo "  📜 ", content.title
  
  # Load expertises as unified content
  for item in pack.expertises:
    let content = parseContentItemToContent(item, "expertise")
    await brain.upsertContent(content)
    echo "  🧠 ", content.title
  
  # Load themes as unified content
  for item in pack.themes:
    let content = parseContentItemToContent(item, "theme")
    await brain.upsertContent(content)
    echo "  🎨 ", content.title
  
  # Load vocabs as unified content
  for item in pack.vocabs:
    let content = parseContentItemToContent(item, "vocab")
    await brain.upsertContent(content)
    echo "  📚 ", content.title
  
  echo "✨ Content pack loaded: ", pack.packId

proc loadAllContentPacks*(contentPath: string): Future[void] {.async.} =
  ## Discover all content packs and load them into the brain
  echo "🧠 Initializing brain connection..."
  let brain = await createBrain()
  
  echo "🔍 Discovering content packs..."
  let packs = discoverContentPacks(contentPath)
  
  echo "📦 Found ", packs.len, " content packs to load"
  
  for pack in packs:
    await populateBrainFromPack(brain, pack)
  
  await brain.close()
  echo "🌟 All content packs loaded into brain successfully!"

# For testing the parser system
when isMainModule:
  echo "🎭 Testing content pack parser..."
  let contentPath = "/Users/rubiana/work/mcp/tekelili/content"
  
  waitFor loadAllContentPacks(contentPath)