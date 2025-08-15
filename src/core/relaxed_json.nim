##[
  Relaxed JSON Parser
  
  Preprocesses JSON with comments and trailing commas to standard JSON,
  then uses std/json for parsing. Supports:
  
  - // single line comments
  - /* multi-line comments */  
  - # hash comments
  - Trailing commas in objects and arrays
  
  Super simple transpiler approach!
]##

import json

type
  ParseState = enum
    psNormal, psString, psSingleComment, psMultiComment, psHashComment

proc stripTrailingCommas(input: string): string  # Forward declaration

proc stripJsonComments*(input: string): string =
  ## Strip comments and trailing commas from relaxed JSON
  result = ""
  var state = psNormal
  var i = 0
  let len = input.len
  
  while i < len:
    let ch = input[i]
    
    case state:
    of psNormal:
      case ch:
      of '"':
        # Entering string
        state = psString
        result.add(ch)
      of '/':
        if i + 1 < len:
          if input[i + 1] == '/':
            # Start single-line comment
            state = psSingleComment
            i += 1  # Skip the second /
          elif input[i + 1] == '*':
            # Start multi-line comment
            state = psMultiComment
            i += 1  # Skip the *
          else:
            result.add(ch)
        else:
          result.add(ch)
      of '#':
        # Start hash comment
        state = psHashComment
      else:
        result.add(ch)
    
    of psString:
      result.add(ch)
      if ch == '"':
        # Check if it's escaped
        var backslashes = 0
        var j = i - 1
        while j >= 0 and input[j] == '\\':
          backslashes += 1
          j -= 1
        
        # If even number of backslashes (including 0), quote is not escaped
        if backslashes mod 2 == 0:
          state = psNormal
    
    of psSingleComment:
      if ch == '\n' or ch == '\r':
        state = psNormal
        result.add(ch)  # Keep the newline
    
    of psHashComment:
      if ch == '\n' or ch == '\r':
        state = psNormal
        result.add(ch)  # Keep the newline
    
    of psMultiComment:
      if ch == '*' and i + 1 < len and input[i + 1] == '/':
        # End multi-line comment
        state = psNormal
        i += 1  # Skip the /
    
    i += 1
  
  # Now strip trailing commas
  result = stripTrailingCommas(result)

proc stripTrailingCommas(input: string): string =
  ## Remove trailing commas before } and ]
  result = ""
  var i = 0
  let len = input.len
  
  while i < len:
    let ch = input[i]
    
    if ch == ',':
      # Look ahead to see if there's only whitespace before } or ]
      var j = i + 1
      var foundClosing = false
      
      while j < len:
        let nextCh = input[j]
        if nextCh in {' ', '\t', '\n', '\r'}:
          j += 1
        elif nextCh in {'}', ']'}:
          foundClosing = true
          break
        else:
          break
      
      if foundClosing:
        # Skip the trailing comma, but keep the whitespace
        while i + 1 < len and input[i + 1] in {' ', '\t', '\n', '\r'}:
          i += 1
          result.add(input[i])
      else:
        result.add(ch)
    else:
      result.add(ch)
    
    i += 1

proc parseRelaxedJson*(input: string): JsonNode =
  ## Parse relaxed JSON (with comments and trailing commas)
  let cleaned = stripJsonComments(input)
  return parseJson(cleaned)

# Convenience procs that match std/json API
proc parseRelaxedJsonFile*(filename: string): JsonNode =
  ## Parse relaxed JSON from file
  let content = readFile(filename)
  return parseRelaxedJson(content)

when isMainModule:
  # Test the relaxed JSON parser
  let testJson = """
  {
    // This is a single line comment
    "name": "test", // Another comment
    "config": {
      /* Multi-line
         comment here */
      "enabled": true,
      "count": 42, // trailing comma coming up
    },
    # Hash comment  
    "items": [
      "first",
      "second", // trailing comma in array
    ], // trailing comma in object
  }
  """
  
  echo "Original relaxed JSON:"
  echo testJson
  echo "\nCleaned JSON:"
  echo stripJsonComments(testJson)
  echo "\nParsed:"
  let parsed = parseRelaxedJson(testJson)
  echo parsed.pretty()