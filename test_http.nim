import asyncdispatch, json, httpx, options
import std/times

proc testHttpServer() {.async.} =
  echo "Starting simple HTTP test server..."
  
  proc handleRequest(request: Request): Future[void] {.async.} =
    echo "Received request: ", request.path.get("")
    echo "About to send response..."
    
    # Simple test response
    let response = %*{"test": "hello world", "timestamp": $now()}
    
    try:
      echo "Calling request.send()..."
      request.send(Http200, $response, none(int), "Content-Type: application/json\r\n")
      echo "request.send() completed successfully"
    except Exception as e:
      echo "Error in request.send(): ", e.msg
  
  try:
    await httpx.runAsync(handleRequest, initSettings(
      port = Port(24681),
      bindAddr = "127.0.0.1"
    ))
  except Exception as e:
    echo "Server error: ", e.msg

when isMainModule:
  echo "Testing httpx response sending..."
  asyncCheck testHttpServer()
  runForever()