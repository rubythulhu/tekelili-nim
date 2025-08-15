## Content Pack Discovery System
##
## Scans for Summary.md files and parses content pack data
## from the mystical filesystem dimensions

import std/[os, strutils, json, tables]

type
  ContentType* = enum
    ctAgent = "agent"
    ctScenario = "scenario" 
    ctExpertise = "expertise"
    ctTheme = "theme"
    ctVocab = "vocab"
  
  ContentItem* = object
    id*: string
    packId*: string
    contentType*: ContentType
    filePath*: string
    metadata*: Table[string, string]
    content*: string
  
  ContentPack* = object
    packId*: string
    name*: string
    summary*: string
    summaryPath*: string
    basePath*: string
    agents*: seq[ContentItem]
    scenarios*: seq[ContentItem]
    expertises*: seq[ContentItem]
    themes*: seq[ContentItem]
    vocabs*: seq[ContentItem]

proc parseFrontmatter(content: string): (Table[string, string], string) =
  ## Extract YAML frontmatter and content from markdown
  let lines = content.splitLines()
  var metadata = initTable[string, string]()
  var contentLines: seq[string] = @[]
  var inFrontmatter = false
  var frontmatterDone = false
  
  for line in lines:
    if line.strip() == "---" and not frontmatterDone:
      if not inFrontmatter:
        inFrontmatter = true
        continue
      else:
        frontmatterDone = true
        inFrontmatter = false
        continue
    
    if inFrontmatter:
      let parts = line.split(":", 1)
      if parts.len == 2:
        metadata[parts[0].strip()] = parts[1].strip()
    elif frontmatterDone:
      contentLines.add(line)
  
  return (metadata, contentLines.join("\n"))

proc parseMarkdownContent(filePath: string, packId: string, contentType: ContentType): ContentItem =
  ## Parse markdown file with frontmatter
  let content = readFile(filePath)
  let (metadata, markdownContent) = parseFrontmatter(content)
  
  let fileName = splitFile(filePath).name
  let itemId = if metadata.hasKey("agent_id"): metadata["agent_id"]
              elif metadata.hasKey("scenario_id"): metadata["scenario_id"] 
              elif metadata.hasKey("expertise_id"): metadata["expertise_id"]
              else: fileName
  
  return ContentItem(
    id: itemId,
    packId: packId,
    contentType: contentType,
    filePath: filePath,
    metadata: metadata,
    content: markdownContent
  )

proc parseJsonContent(filePath: string, packId: string, contentType: ContentType): ContentItem =
  ## Parse JSON theme or vocab file
  let jsonContent = readFile(filePath)
  let jsonNode = parseJson(jsonContent)
  
  var metadata = initTable[string, string]()
  if jsonNode.hasKey("name"):
    metadata["name"] = jsonNode["name"].getStr()
  if jsonNode.hasKey("description"):
    metadata["description"] = jsonNode["description"].getStr()
  if jsonNode.hasKey("version"):
    metadata["version"] = jsonNode["version"].getStr()
  if jsonNode.hasKey("author"):
    metadata["author"] = jsonNode["author"].getStr()
  
  let fileName = splitFile(filePath).name
  
  return ContentItem(
    id: fileName,
    packId: packId,
    contentType: contentType,
    filePath: filePath,
    metadata: metadata,
    content: jsonContent
  )

proc scanPackDirectory(packPath: string, packId: string): ContentPack =
  ## Scan a content pack directory for all content
  result = ContentPack(
    packId: packId,
    basePath: packPath,
    summaryPath: packPath / "Summary.md"
  )
  
  # Parse Summary.md for pack metadata
  if fileExists(result.summaryPath):
    let summaryContent = readFile(result.summaryPath)
    let lines = summaryContent.splitLines()
    if lines.len > 0:
      result.name = lines[0].replace("#", "").strip()
      result.summary = summaryContent
  
  # Scan subdirectories for content
  let subdirs = @["dossiers", "scenarios", "expertises", "themes", "vocabs"]
  
  for subdir in subdirs:
    let subdirPath = packPath / subdir
    if dirExists(subdirPath):
      for kind, path in walkDir(subdirPath):
        if kind == pcFile:
          let ext = splitFile(path).ext.toLower()
          
          case subdir:
          of "dossiers":
            if ext == ".md":
              result.agents.add(parseMarkdownContent(path, packId, ctAgent))
          of "scenarios":
            if ext == ".md":
              result.scenarios.add(parseMarkdownContent(path, packId, ctScenario))
          of "expertises":
            if ext == ".md":
              result.expertises.add(parseMarkdownContent(path, packId, ctExpertise))
          of "themes":
            if ext == ".json":
              result.themes.add(parseJsonContent(path, packId, ctTheme))
          of "vocabs":
            if ext == ".json":
              result.vocabs.add(parseJsonContent(path, packId, ctVocab))

proc discoverContentPacks*(basePath: string): seq[ContentPack] =
  ## Discover all content packs by scanning for Summary.md files
  result = @[]
  
  # Find all Summary.md files recursively
  for summaryPath in walkDirRec(basePath, {pcFile}):
    if extractFilename(summaryPath) == "Summary.md":
      let packPath = parentDir(summaryPath)
      let packId = extractFilename(packPath)
      
      # Skip if this is a nested pack (like experts/backend/Summary.md)
      # We want to handle nested packs correctly
      let relativePath = packPath.replace(basePath & "/", "")
      let pathParts = relativePath.split("/")
      
      # Create appropriate pack ID for nested packs
      let finalPackId = if pathParts.len > 1:
        pathParts.join("-")
      else:
        packId
      
      let pack = scanPackDirectory(packPath, finalPackId)
      result.add(pack)

# For testing the discovery system
when isMainModule:
  echo "🔮 Scanning the dimensional content archives..."
  let contentPath = "/Users/rubiana/work/mcp/tekelili/content"
  let packs = discoverContentPacks(contentPath)
  
  echo "✨ Found ", packs.len, " content packs in the void:"
  for pack in packs:
    echo "  📦 ", pack.packId, " - ", pack.name
    echo "    🎭 Agents: ", pack.agents.len
    echo "    📜 Scenarios: ", pack.scenarios.len  
    echo "    🧠 Expertises: ", pack.expertises.len
    echo "    🎨 Themes: ", pack.themes.len
    echo "    📚 Vocabs: ", pack.vocabs.len
    echo ""