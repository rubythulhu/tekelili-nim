##[
  Schema Macros - Beautiful Type-Safe Tool Definitions
  
  Provides macros for defining clean tool schemas without JsonNode hell.
  Automatically generates JSON schemas from Nim types.
]##

import macros, json, strutils, options, typetraits

# Helper to convert Nim types to JSON schema
proc typeToJsonSchema(typeNode: NimNode): JsonNode =
  case typeNode.kind:
  of nnkIdent:
    let typeName = typeNode.strVal
    case typeName:
    of "string": return %*{"type": "string"}
    of "int", "int32", "int64": return %*{"type": "integer"}
    of "float", "float32", "float64": return %*{"type": "number"}
    of "bool": return %*{"type": "boolean"}
    else: return %*{"type": "object"}  # Custom type
  of nnkBracketExpr:
    if typeNode[0].strVal == "seq":
      return %*{
        "type": "array",
        "items": typeToJsonSchema(typeNode[1])
      }
    elif typeNode[0].strVal == "Option":
      let schema = typeToJsonSchema(typeNode[1])
      # Optional field - will be handled at field level
      return schema
    else:
      return %*{"type": "object"}
  else:
    return %*{"type": "object"}

proc extractDocComment(node: NimNode): string =
  ## Extract documentation comment from a node
  if node.kind == nnkCommentStmt:
    return node.strVal.strip.replace("## ", "").replace("##", "")
  return ""

proc generateSchemaFromType(typeDef: NimNode): JsonNode =
  ## Generate JSON schema from a Nim object type definition
  let schema = %*{
    "type": "object",
    "properties": newJObject(),
    "required": newJArray()
  }
  
  # Find the object definition
  var objectDef: NimNode
  for child in typeDef:
    if child.kind == nnkTypeDef:
      for subchild in child:
        if subchild.kind == nnkObjectTy:
          objectDef = subchild
          break
  
  if objectDef.isNil:
    return schema
  
  # Process fields
  for field in objectDef[2]:  # recList
    if field.kind == nnkIdentDefs:
      let fieldName = field[0].strVal
      let fieldType = field[1]
      
      # Check if field is optional (Option[T])
      var isOptional = false
      var actualType = fieldType
      if fieldType.kind == nnkBracketExpr and fieldType[0].strVal == "Option":
        isOptional = true
        actualType = fieldType[1]
      
      # Generate field schema
      let fieldSchema = typeToJsonSchema(actualType)
      
      # Look for doc comment in previous node (if any)
      var description = ""
      # In practice, we'd need better doc comment extraction
      
      if description != "":
        fieldSchema["description"] = %description
      
      schema["properties"][fieldName] = fieldSchema
      
      # Add to required fields if not optional
      if not isOptional:
        schema["required"].add(%fieldName)
  
  return schema

macro generateSchema*(typeDef: untyped): untyped =
  ## Generate a JSON schema from a type definition
  let schema = generateSchemaFromType(typeDef)
  let schemaJson = $schema
  result = quote do:
    parseJson(`schemaJson`)