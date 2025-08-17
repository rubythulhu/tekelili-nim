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

# Local dependencies - use path dependencies for development
# Note: ia and tfidf should be installed via nimble develop first

# Build tasks using organized cache structure
task build, "Build optimized binary with static linking":
  exec "mkdir -p build/release build/obj/release"
  exec """PKG_CONFIG_PATH=/opt/homebrew/Cellar/postgresql@15/15.13/lib/pkgconfig nim c -d:release -d:ssl --opt:speed --nimcache:build/obj/release -o:build/release/tekelili --dynlibOverride:pq --dynlibOverride:libgit2 --passL:"-L/opt/homebrew/opt/postgresql@15/lib -L/opt/homebrew/opt/gettext/lib -L/opt/homebrew/opt/openssl@3/lib -L/opt/homebrew/lib -lpq -lpgcommon -lpgport -lintl -lgssapi_krb5 -lm -lldap_r -lssl -lcrypto -lgit2" src/tekelili.nim"""

task debug, "Build debug binary with static linking":
  exec "mkdir -p build/debug build/obj/debug"  
  exec """PKG_CONFIG_PATH=/opt/homebrew/Cellar/postgresql@15/15.13/lib/pkgconfig nim c -d:debug -d:ssl --nimcache:build/obj/debug -o:build/debug/tekelili --dynlibOverride:pq --dynlibOverride:libgit2 --passL:"-L/opt/homebrew/opt/postgresql@15/lib -L/opt/homebrew/opt/gettext/lib -L/opt/homebrew/opt/openssl@3/lib -L/opt/homebrew/lib -lpq -lpgcommon -lpgport -lintl -lgssapi_krb5 -lm -lldap_r -lssl -lcrypto -lgit2" src/mcp.nim"""

task mcp, "Build MCP server only (bypasses old command system)":
  exec "mkdir -p build/debug build/obj/debug"
  exec """nim c -d:debug --nimcache:build/obj/debug -o:build/debug/tekelili-mcp --dynlibOverride:libgit2 --passL:"-L/opt/homebrew/lib -lgit2" src/mcp.nim"""

task test, "Run tests":
  exec "mkdir -p build/test build/obj/test"
  exec "nim c -r --nimcache:build/obj/test tests/test_tekelili.nim"

task test_brain, "Test brain functionality":
  exec "mkdir -p build/test build/obj/test"
  exec "nim c -r --nimcache:build/obj/test src/brain/test_brain.nim"