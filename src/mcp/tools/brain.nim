##[
  Brain Tools - Core Template and Utilities
  
  Provides template-based CRUD tool generation for all brain-backed collections.
  Each collection gets: save, get, list, search, delete tools automatically.
]##

import asyncdispatch, json, strutils, options, sequtils
import ia
import ../../brain/brain, ../../brain/config

# Singleton brain instance for all tools
var brainInstance: Brain = nil

proc getBrainInstance*(): Future[Brain] {.async.} =
  ## Get or create the singleton brain instance
  if brainInstance == nil:
    brainInstance = await createBrain()
  return brainInstance

# Helper to convert JSON args to options
proc getOptionalString*(args: JsonNode, key: string): Option[string] =
  if args.hasKey(key) and args[key].kind != JNull:
    return some(args[key].getStr())
  return none(string)

proc getOptionalInt*(args: JsonNode, key: string): Option[int] =
  if args.hasKey(key) and args[key].kind != JNull:
    return some(args[key].getInt())
  return none(int)

proc getOptionalSeq*(args: JsonNode, key: string): seq[string] =
  if args.hasKey(key) and args[key].kind == JArray:
    return args[key].mapIt(it.getStr())
  return @[]

# Success response helper
proc successResponse*(message: string = "Success", data: JsonNode = nil): JsonNode =
  result = %*{"success": true, "message": message}
  if data != nil:
    result["data"] = data

# Error response helper
proc errorResponse*(message: string): JsonNode =
  return %*{"success": false, "error": message}

##[
  Template for generating CRUD tools for any brain collection type.
  
  Generates 5 tools for each type:
  - save_[type]: Create or update
  - get_[type]: Get by ID
  - list_[type]s: List all with optional filters
  - search_[type]: Full-text search
  - delete_[type]: Soft delete/archive
]##
template defineCrudTools*(sv: McpServer, typeName: static[string], 
                         IdType: typedesc, ObjType: typedesc,
                         upsertProc, getProc, listProc, searchProc, deleteProc: untyped) =
  
  # CREATE/UPDATE tool
  discard sv.registerTool("save_" & typeName, "Save or update " & typeName & " item",
    newJObject(),  # inputSchema - TODO: Generate proper schema
    proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
      try:
        let brain = await getBrainInstance()
        # Let the specific implementation handle argument parsing
        let result = await upsertProc(brain, args)
        return successResponse("Saved " & typeName, result)
      except Exception as e:
        return errorResponse("Failed to save " & typeName & ": " & e.msg)
  )
  
  # READ tool  
  discard sv.registerTool("get_" & typeName, "Get " & typeName & " by ID",
    newJObject(),  # inputSchema - TODO: Generate proper schema
    proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
      try:
        let brain = await getBrainInstance()
        let id = args["id"].getStr()
        let result = await getProc(brain, IdType(id))
        if result.isSome:
          return successResponse("Found " & typeName, %result.get())
        else:
          return errorResponse(capitalizeAscii(typeName) & " not found")
      except Exception as e:
        return errorResponse("Failed to get " & typeName & ": " & e.msg)
  )
  
  # LIST tool
  discard sv.registerTool("list_" & typeName & "s", "List all " & typeName & "s",
    newJObject(),  # inputSchema - TODO: Generate proper schema
    proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
      try:
        let brain = await getBrainInstance()
        let limit = args.getOptionalInt("limit").get(20)
        let results = await listProc(brain, limit, args)
        return successResponse("Listed " & typeName & "s", %results)
      except Exception as e:
        return errorResponse("Failed to list " & typeName & "s: " & e.msg)
  )
  
  # SEARCH tool
  discard sv.registerTool("search_" & typeName, "Search " & typeName & "s",
    newJObject(),  # inputSchema - TODO: Generate proper schema
    proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
      try:
        let brain = await getBrainInstance()
        let query = args["query"].getStr()
        let limit = args.getOptionalInt("limit").get(20)
        let results = await searchProc(brain, query, limit, args)
        return successResponse("Search completed", %results)
      except Exception as e:
        return errorResponse("Failed to search " & typeName & "s: " & e.msg)
  )
  
  # DELETE tool (usually soft delete)
  discard sv.registerTool("delete_" & typeName, "Delete/archive " & typeName,
    newJObject(),  # inputSchema - TODO: Generate proper schema
    proc(args: JsonNode): Future[JsonNode] {.async, gcsafe.} =
      try:
        let brain = await getBrainInstance()
        let id = args["id"].getStr()
        await deleteProc(brain, IdType(id))
        return successResponse("Deleted " & typeName)
      except Exception as e:
        return errorResponse("Failed to delete " & typeName & ": " & e.msg)
  )

# Base setup for brain tools
proc setupBrainTools*(sv: McpServer): Future[void] {.async.} =
  ## Initialize brain instance and set up core utilities
  discard await getBrainInstance()
  echo "🧠 Brain tools initialized successfully"