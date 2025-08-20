# Hello System & Brain Access Implementation Checklist

## System Overview

The tekelili platform provides a dynamic agent embodiment system where users can sign in as AI characters with rich personalities, technical expertise, and development history. This implementation rebuilds the core MCP (Model Context Protocol) interface after previous attempts created non-functional placeholder code that didn't integrate with the actual brain database.

**What we're building:**
- **Agent Sign-In System**: Two interfaces (hello prompt for humans, sign-in tool for agents) that load character personalities from the brain database and create rich system prompts
- **Comprehensive Brain Access**: Full CRUD and search tools for three main data types (Content, Knowledge, Developments) with proper MCP resource exposure
- **Unified Search**: Cross-type search that combines codebase, character data, project knowledge, and development history

**Why this approach:**
The previous implementation created fake placeholder responses instead of connecting to the actual PostgreSQL/SQLite brain database. The new system uses a template-based approach to reduce code duplication while providing full CRUD operations across all brain data types. The hello system creates dynamic system prompts by combining base tekelili context, character dossiers, recent developments, loaded technical expertise, and project-specific overrides.

**How it works:**
The brain database contains three main collection types that share full-text search indices: Content (character dossiers, scenarios, expertise, themes, vocabularies from content packs), Knowledge (shift logs, knowledge entries, handoffs from project work), and Developments (awards, accomplishments, accolades for long-term agent growth). Each collection gets its own MCP namespace with full CRUD tools, plus dynamic resources that can be accessed by URI but don't clutter the manifest. The hello system fuzzy-matches user input against agent names, loads the complete character context, and assembles a comprehensive system prompt that gives the agent full personality and background.

**Technical architecture:**
Uses Nim templates in sugar.nim to generate consistent CRUD interfaces, PostgreSQL trigram fuzzy matching with SQLite fallbacks, resource URI scheme (agent://pack/id, knowledge://project/item, etc.), and MCP dynamic resources for scalable access to large datasets without manifest bloat.

---

This checklist tracks the implementation, **prioritizing brain access tools first (easier to test independently), then hello system integration**.

## 🧹 Cleanup & Setup

- [ ] Create `kill-me-soon/` directory and move old MCP files
  - [ ] Move `src/mcp/setup.nim` to `kill-me-soon/`
  - [ ] Move entire `src/mcp/` folder contents to `kill-me-soon/mcp/`
  - [ ] Move `src/core/tools.nim` to `kill-me-soon/tools.nim`
  - [ ] Check if `src/schema.nim` can be removed (verify it's migrated to iä)
- [ ] Create fresh `src/mcp/` directory structure

## 📁 Core Architecture Files

- [ ] **src/mcp.nim** - Main setup logic and singleton server export
  - [ ] Instantiate new iä server instance
  - [ ] Run setup() from all mcp/ modules
  - [ ] Export as singleton for other modules
  - [ ] Import all namespace modules (content, knowledge, developments, search, codebase)
  
- [ ] **src/mcp/sugar.nim** - Template system for CRUD operations
  - [ ] Resource URI generation/parsing utilities
  - [ ] `crudTools` template for full CRUD operations
  - [ ] `searchTool` template with FTS/TFIDF integration
  - [ ] `dynamicResource` helpers (placeholder for future iä integration)

## 🧠 Brain Access Tools (PRIORITY 1 - Easy to test independently)

### Brain Access - Content Namespace

- [ ] **src/mcp/content.nim** - Content pack access
  - [ ] Main `content` namespace with CRUD tools
  - [ ] Content search tool with snippet generation (TODO stubs ready for brain integration)
  - [ ] Dynamic resource registration for content:// (awaiting iä integration)
  - [ ] **Subtype namespaces**:
    - [ ] `agent` namespace (agent:// resources)
    - [ ] `scenario` namespace (scenario:// resources)  
    - [ ] `expertise` namespace (expertise:// resources)
    - [ ] `theme` namespace (theme:// resources)
    - [ ] `vocab` namespace (vocab:// resources)

### Brain Access - Knowledge Namespace

- [ ] **src/mcp/knowledge.nim** - Project knowledge access
  - [ ] Main `knowledge` namespace with CRUD tools
  - [ ] Knowledge search tool with snippet generation (TODO stubs ready for brain integration)
  - [ ] Dynamic resource registration for knowledge:// (awaiting iä integration)
  - [ ] **Subtype namespaces** (based on knowledge_type):
    - [ ] Shift logs access (`shift` namespace)
    - [ ] Knowledge base entries access (main `knowledge` namespace)
    - [ ] Hand-offs access (`handoff` namespace)
    - [ ] Other knowledge types as needed

### Brain Access - Developments Namespace

- [ ] **src/mcp/developments.nim** - Agent development tracking
  - [ ] Main `developments` namespace with CRUD tools
  - [ ] Developments search tool with snippet generation (TODO stubs ready for brain integration)
  - [ ] Dynamic resource registration for developments:// (awaiting iä integration)
  - [ ] **Subtype namespaces** (based on development types):
    - [ ] Awards access (`award` namespace)
    - [ ] Accolades access (`accolade` namespace with award tool)
    - [ ] Accomplishments access (`accomplishment` namespace)
    - [ ] Other development types as needed

### Search Systems

- [ ] **src/mcp/codebase.nim** - Codebase search tools
  - [ ] File content search, file discovery, symbol search (TODO stubs ready for srcidx integration)
  - [ ] Language-specific search tools (Nim and TypeScript)
  - [ ] File operations namespace (read, list, info)
  - [ ] No brain dependency (direct file system access)

- [ ] **src/mcp/search.nim** - Unified search tool
  - [ ] Multiple search strategies (unified, brain-only, codebase-only, semantic)
  - [ ] Agent-specific and pack-specific search namespaces
  - [ ] Project-specific search capabilities
  - [ ] Results grouped by type with configurable collection inclusion
  - [ ] Optional type filtering parameters
  - [ ] Resource URI generation for all result types (TODO stubs ready for brain integration)

## 🎭 Hello/Sign-In System (PRIORITY 2 - After brain tools are working)

- [ ] **src/mcp/hello.nim** - Agent sign-in tools (no namespace)
  - [ ] Create `src/system_prompt.md` with tekelili system introduction
  - [ ] **Hello Prompt Implementation**:
    - [ ] Parameter parsing (random/choose/search string/empty)
    - [ ] Client completion support detection
    - [ ] Exact content_id matching
    - [ ] Exact agent_id matching (unqualified)
    - [ ] Fuzzy matching via brain API
    - [ ] Error handling for no/multiple matches
  - [ ] **Sign-In Tool Implementation**:
    - [ ] content_id or random parameter handling
    - [ ] Optional pack filter support
    - [ ] Optional expertises array parameter
    - [ ] Random selection from filtered results
  - [ ] **MAIN SIGN-IN FLOW**:
    - [ ] Tekelili system prompt loading (staticRead)
    - [ ] User/project prompt injection (placeholder comments)
    - [ ] User/project override injection (placeholder comments)
    - [ ] Agent dossier loading from brain
    - [ ] Expertise selection and loading
    - [ ] Recent developments query (title + resource URI)
    - [ ] Recent shifts query (summary + resource URI)
    - [ ] Single concatenated prompt generation
  - [ ] **Expertise Loading Tool**:
    - [ ] `load_expertise` tool with content_id parameter
    - [ ] Temporary session context modification
    - [ ] Full-text search for expertise matching
  - [ ] **Expertise Prompt** (future: for `/tekelili:level-up tauri` style commands)
    - [ ] Note: Deferred to "after scenarios" implementation phase

## 🛠 Brain API Enhancements

- [ ] **Fuzzy matching support in brain API**
  - [ ] PostgreSQL implementation using pg_trgm similarity
  - [ ] SQLite fallback implementation with simpler matching
  - [ ] Brain backend-specific fuzzy search methods

- [ ] **Resource URI system integration**
  - [ ] Bidirectional URI mapping in brain operations
  - [ ] URI format: `{content_type}://{pack_id}/{item_id}`
  - [ ] Dynamic resource resolution

## 🧪 Testing & Integration

- [ ] **Hello system testing**
  - [ ] Test hello prompt with various parameters
  - [ ] Test sign-in tool with content_ids and random selection
  - [ ] Test expertise loading functionality
  - [ ] Verify system prompt generation and formatting

- [ ] **Brain access testing**
  - [ ] Test CRUD operations for all namespaces
  - [ ] Test search functionality across all types
  - [ ] Test dynamic resource access
  - [ ] Verify resource URI generation/parsing

- [ ] **Claude Code integration testing**
  - [ ] Verify hello prompt appears in Claude Code
  - [ ] Test completion support detection
  - [ ] Test full agent sign-in workflow

## 📝 Documentation

- [ ] **Update system documentation**
  - [ ] Document new namespace structure
  - [ ] Document resource URI format
  - [ ] Document hello system workflow
  - [ ] Update MCP tool/prompt references

---

## Implementation Notes

- All CRUD templates generate: create, read, update, delete, list operations
- Dynamic resources don't appear in resources/list but are accessible via resources/read
- Fuzzy matching should use brain API for backend-appropriate implementation
- System prompt format includes structured sections with clear delineation
- Resource URIs use content type as scheme (agent://, expertise://, knowledge://, etc.)
- Expertise loading is temporary session modification, not persistent character changes