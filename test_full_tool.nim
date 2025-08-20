##[
  Test Full Tool Registration with Doc Comments
  
  This test verifies the complete flow of tool registration
  with doc comment extraction and schema generation.
]##

import json, tables, options, asyncdispatch
import ia

# Create a test server
let server = newMcpServer("test-server", "1.0.0", newStdioTransport())

# Test tool with iaDesc pragma format
server.tool "search_content", "Search for content with filters":
  type
    SearchParams = object
      query {.iaDesc: "Search query text to match against content".}: string
      pack {.iaDesc: "Optional pack filter (e.g. \"shoggoths-team\")".}: Option[string] 
      limit {.iaDesc: "Maximum results to return (default: 20)".}: Option[int]
    
    SearchResult = object
      items: seq[string]
      total: int

  proc(params: SearchParams): SearchResult =
    # Simple implementation
    SearchResult(items: @["test1", "test2"], total: 2)

# Now test schema generation
proc testToolSchema() =
  echo "🧪 Testing tool registration with doc comments..."
  
  # Check if the tool was registered
  if server.events.hasKey("search_content"):
    echo "✅ Tool 'search_content' registered successfully"
    let event = server.events["search_content"] 
    echo "📋 Tool input schema:"
    echo event.input.pretty()
    
    # Check for field descriptions in the schema
    if event.input.hasKey("properties"):
      let props = event.input["properties"]
      
      if props.hasKey("query") and props["query"].hasKey("description"):
        echo "✅ Field 'query' has description: ", props["query"]["description"]
      else:
        echo "❌ Field 'query' missing description"
        
      if props.hasKey("pack") and props["pack"].hasKey("description"):
        echo "✅ Field 'pack' has description: ", props["pack"]["description"]
      else:
        echo "❌ Field 'pack' missing description"
        
      if props.hasKey("limit") and props["limit"].hasKey("description"):
        echo "✅ Field 'limit' has description: ", props["limit"]["description"]
      else:
        echo "❌ Field 'limit' missing description"
    else:
      echo "❌ Schema missing 'properties' field"
  else:
    echo "❌ Tool 'search_content' not found"

when isMainModule:
  testToolSchema()