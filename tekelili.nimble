# Package
version       = "0.1.0"
author        = "Tekelili Contributors"
description   = "Unified Tekelili Platform - Agent-driven development platform"
license       = "MIT"
srcDir        = "src"
bin           = @["tekelili"]

# Dependencies
requires "nim >= 2.0.0"
requires "parsetoml"
requires "db_connector"

# Local dependencies - ia is linked via nim.cfg path

# Build tasks using organized cache structure
task build, "Build debug binary (default for development)":
  exec "mkdir -p build/debug build/obj/debug"  
  exec """nim c -d:debug -d:ssl --nimcache:build/obj/debug -o:build/debug/tekelili src/tekelili.nim"""

task release, "Build optimized release binary with static linking":
  exec "mkdir -p build/release build/obj/release"
  exec """nim c -d:release -d:ssl --opt:speed --nimcache:build/obj/release -o:build/release/tekelili --passL:"-L/opt/homebrew/lib -lpq -lgit2 -lz -framework CoreFoundation" src/tekelili.nim"""

task debug, "Build debug binary (alias for build task)":
  exec "mkdir -p build/debug build/obj/debug"  
  exec """nim c -d:debug -d:ssl --nimcache:build/obj/debug -o:build/debug/tekelili src/tekelili.nim"""

task mcp, "Build MCP server only (bypasses old command system)":
  exec "mkdir -p build/debug build/obj/debug"
  exec """nim c -d:debug --nimcache:build/obj/debug -o:build/debug/tekelili-mcp --dynlibOverride:libgit2 --passL:"-L/opt/homebrew/lib -lgit2" src/mcp.nim"""

task test, "Run tests":
  exec "mkdir -p build/test build/obj/test"
  exec "nim c -r --nimcache:build/obj/test tests/test_tekelili.nim"

task test_brain, "Test brain functionality":
  exec "mkdir -p build/test build/obj/test"
  exec "nim c -r --nimcache:build/obj/test src/brain/test_brain.nim"

task static, "Build fully static binary":
  exec "mkdir -p build/static build/obj/static"
  # First compile to object files without linking
  exec """nim c --noLinking -d:debug -d:staticLink --nimcache:build/obj/static src/tekelili.nim"""
  # Then manually link with static libraries  
  exec """clang -o build/static/tekelili build/obj/static/*.o /opt/homebrew/lib/libpq.a /opt/homebrew/lib/libgit2.a /opt/homebrew/opt/gettext/lib/libintl.a /opt/homebrew/opt/openssl@3/lib/libssl.a /opt/homebrew/opt/openssl@3/lib/libcrypto.a -framework Security -framework CoreFoundation -lgssapi_krb5 -lm -lldap_r -lz -ldl"""