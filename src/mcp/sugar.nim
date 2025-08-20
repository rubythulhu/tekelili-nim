##[
  MCP Sugar Templates - CRUD & Search Generation
  
  Template system for generating consistent CRUD operations and search tools
  across all brain data types (content, knowledge, developments).
]##

import asyncdispatch, json
import ia
import ../brain/[brain, factory]

# Template for generating content CRUD operations (use inside server.namespace block)
template contentCrudTools*(server: McpServer, namespace: string, 
                           SearchParams, SearchResult, Item, ByIdParams, FullData: typedesc) =
  
  # Search tool
  server.tool "search", "Search " & namespace & " with full-text search":
    proc(params: SearchParams): Future[SearchResult] {.async.} =
      # TODO: Call brain API and convert to our result format
      raise newException(ValueError, "Content search not yet implemented")
  
  # Get by ID tool
  server.tool "get", "Get full " & namespace & " data by ID":
    proc(params: ByIdParams): Future[FullData] {.async.} =
      # TODO: Call brain API and convert to our result format
      raise newException(ValueError, "Content get not yet implemented")
  
  # Create tool
  server.tool "create", "Create new " & namespace & " entry":
    proc(params: FullData): Future[Item] {.async.} =
      # TODO: Call brain API
      raise newException(ValueError, "Content creation not yet implemented")
  
  # Update tool  
  server.tool "update", "Update existing " & namespace & " entry":
    proc(params: FullData): Future[Item] {.async.} =
      # TODO: Call brain API
      raise newException(ValueError, "Content updates not yet implemented")
  
  # Delete tool
  server.tool "delete", "Delete " & namespace & " entry by ID":
    proc(params: ByIdParams): Future[bool] {.async.} =
      # TODO: Call brain API
      raise newException(ValueError, "Content deletion not yet implemented")
  
  # List all tool
  server.tool "list", "List all " & namespace & " entries":
    proc(): Future[SearchResult] {.async.} =
      # TODO: Call brain API with empty query to list all
      raise newException(ValueError, "Content listing not yet implemented")

# Template for generating standalone search tools
template searchTool*(server: McpServer, toolName: string, description: string,
                    SearchParams, SearchResult: typedesc,
                    brainSearchProc: untyped) =
  
  server.tool toolName, description:
    proc(params: SearchParams): Future[SearchResult] {.async.} =
      brainSearchProc(params)