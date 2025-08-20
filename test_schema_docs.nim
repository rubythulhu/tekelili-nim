##[
  Test iaDesc Pragma Schema Generation
  
  This test verifies that field descriptions from iaDesc pragmas
  are properly extracted and included in JSON schemas.
]##

import json, tables, options
import src/mcp/content  # Import our types with iaDesc pragmas
import ia

# Test that schema generation includes field descriptions from iaDesc pragmas
proc testSchemaDocExtraction() =
  echo "🧪 Testing iaDesc pragma schema generation..."
  
  # Generate schema using the compile-time pragma extraction
  let schema = generateSchemaForTypeWithPragmas(ContentSearchParams)
  echo "Generated schema:"
  echo schema.pretty()
  
  # Check if field descriptions are present
  if schema.hasKey("properties"):
    let props = schema["properties"]
    if props.hasKey("query") and props["query"].hasKey("description"):
      echo "✅ Field 'query' has description: ", props["query"]["description"]
    else:
      echo "❌ Field 'query' missing description"
      
    if props.hasKey("pack") and props["pack"].hasKey("description"):
      echo "✅ Field 'pack' has description: ", props["pack"]["description"] 
    else:
      echo "❌ Field 'pack' missing description"
      
    if props.hasKey("content_type") and props["content_type"].hasKey("description"):
      echo "✅ Field 'content_type' has description: ", props["content_type"]["description"]
    else:
      echo "❌ Field 'content_type' missing description"
      
    if props.hasKey("limit") and props["limit"].hasKey("description"):
      echo "✅ Field 'limit' has description: ", props["limit"]["description"]
    else:
      echo "❌ Field 'limit' missing description"
  else:
    echo "❌ Schema missing 'properties' field"

when isMainModule:
  testSchemaDocExtraction()