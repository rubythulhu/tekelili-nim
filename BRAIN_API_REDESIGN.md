# Brain API Redesign - Concept-Based Architecture

## Overview

The tekelili brain system is being redesigned from method-based inheritance to a concept-based architecture. This enables extensible brain implementations while maintaining type safety and clean APIs. The new design supports three mega-collections (Content, Knowledge, Developments) that share full-text search indices but have distinct metadata structures.

## Core Philosophy

**Shared Storage, Typed Access**: All items within a collection share the same table and search indices, but provide type-safe APIs through distinct wrapper types and filtered access methods.

**Extension-First Design**: Brain implementations satisfy a concept rather than inheriting from a base class, making it trivial for users to create custom brain backends (Redis, IPFS, distributed systems, etc.).

**Zero-Migration Type Addition**: New content/knowledge/development types can be added purely in code without database schema changes.

## Architecture

### Three Mega-Collections

1. **Content**: Static content from packs (agents, scenarios, expertise, themes, vocabs)
   - Metadata: pack associations, no authorship
   - Types: determined by `content_type` string field

2. **Knowledge**: Project-scoped dynamic content (notes, handoffs, shift logs, docs)
   - Metadata: project association, human/agent authorship
   - Types: determined by `knowledge_type` string field

3. **Developments**: Personal agent growth tracking (traits, accomplishments, accolades, awards)
   - Metadata: associate/target agent, source human/agent
   - Types: determined by `development_type` string field

### Type Safety Strategy

Each collection uses distinct wrapper types around the base collection type:

```nim
# Base collection types
type
  Content* = object
    contentId*: ContentId
    contentType*: string      # "agent", "scenario", "expertise", "theme", "vocab"
    packId*: PackId
    # ... shared fields
    
  Knowledge* = object
    knowledgeId*: KnowledgeId
    knowledgeType*: string    # "note", "handoff", "shift_log", "doc"
    projectId*: string
    # ... shared fields
    
  Development* = object
    developmentId*: DevelopmentId
    developmentType*: string  # "trait", "accomplishment", "accolade", "award"
    agentId*: AgentId
    # ... shared fields

# Type-safe distinct wrappers
type
  Agent* = distinct Content      # contentType == "agent"
  Scenario* = distinct Content   # contentType == "scenario"
  Expertise* = distinct Content  # contentType == "expertise"
  Theme* = distinct Content      # contentType == "theme"
  Vocab* = distinct Content      # contentType == "vocab"
  
  Note* = distinct Knowledge     # knowledgeType == "note"
  Handoff* = distinct Knowledge  # knowledgeType == "handoff"
  ShiftLog* = distinct Knowledge # knowledgeType == "shift_log"
  
  Trait* = distinct Development     # developmentType == "trait"
  Accomplishment* = distinct Development # developmentType == "accomplishment"
  Accolade* = distinct Development      # developmentType == "accolade"
  Award* = distinct Development         # developmentType == "award"
```

## Brain Concept Definition

```nim
type BrainConcept* = concept brain
  # Core collection operations
  searchContent(brain, string, seq[string], int) is Future[seq[Content]]
  getContent(brain, ContentId) is Future[Option[Content]]
  upsertContent(brain, Content) is Future[void]
  deleteContent(brain, ContentId) is Future[bool]
  listContent(brain, seq[string], int) is Future[seq[Content]]
  
  searchKnowledge(brain, string, seq[string], int) is Future[seq[Knowledge]]
  getKnowledge(brain, KnowledgeId) is Future[Option[Knowledge]]
  upsertKnowledge(brain, Knowledge) is Future[void]
  deleteKnowledge(brain, KnowledgeId) is Future[bool]
  listKnowledge(brain, seq[string], int) is Future[seq[Knowledge]]
  
  searchDevelopments(brain, string, seq[string], int) is Future[seq[Development]]
  getDevelopment(brain, DevelopmentId) is Future[Option[Development]]
  upsertDevelopment(brain, Development) is Future[void]
  deleteDevelopment(brain, DevelopmentId) is Future[bool]
  listDevelopments(brain, seq[string], int) is Future[seq[Development]]
  
  # Unified cross-collection search
  searchAll(brain, string, int) is Future[SearchAllResult]
```

## Template-Generated Type-Safe Methods

```nim
# Template that generates type-specific methods for each subtype
template defineContentSubtype*(SubType: typedesc, typeStr: string) =
  proc `search SubType`*(brain: BrainConcept, query: string, limit: int = 20): Future[seq[SubType]] {.async.} =
    let contents = await brain.searchContent(query, @[typeStr], limit)
    result = contents.mapIt(SubType(it))
  
  proc `get SubType`*(brain: BrainConcept, id: ContentId): Future[Option[SubType]] {.async.} =
    let contentOpt = await brain.getContent(id)
    if contentOpt.isSome and contentOpt.get.contentType == typeStr:
      result = some(SubType(contentOpt.get))
    else:
      result = none(SubType)
  
  proc `upsert SubType`*(brain: BrainConcept, item: SubType): Future[void] {.async.} =
    var content = Content(item)
    content.contentType = typeStr
    await brain.upsertContent(content)
  
  proc `delete SubType`*(brain: BrainConcept, id: ContentId): Future[bool] {.async.} =
    await brain.deleteContent(id)
  
  proc `list SubType`*(brain: BrainConcept, limit: int = 20): Future[seq[SubType]] {.async.} =
    let contents = await brain.listContent(@[typeStr], limit)
    result = contents.mapIt(SubType(it))

# Generate methods for all content subtypes
defineContentSubtype(Agent, "agent")
defineContentSubtype(Scenario, "scenario")
defineContentSubtype(Expertise, "expertise")
defineContentSubtype(Theme, "theme")
defineContentSubtype(Vocab, "vocab")

# Similar templates for Knowledge and Development subtypes
template defineKnowledgeSubtype*(SubType: typedesc, typeStr: string) = ...
template defineDevelopmentSubtype*(SubType: typedesc, typeStr: string) = ...
```

## Implementation Requirements

### PostgreSQL Backend (pg.nim)

```nim
type PgBrain* = object
  pool: PgPool
  config: PgConfig

# Core implementations that satisfy BrainConcept
proc searchContent*(brain: PgBrain, query: string, contentTypes: seq[string] = @[], limit: int = 20): Future[seq[Content]] {.async.} =
  # Use PostgreSQL FTS with ts_vector and ts_query
  # Apply contentTypes filter if provided
  # Return Content objects with FTS snippets in summary fields

proc getContent*(brain: PgBrain, contentId: ContentId): Future[Option[Content]] {.async.} =
  # Direct lookup by primary key
  
proc upsertContent*(brain: PgBrain, content: Content): Future[void] {.async.} =
  # INSERT ON CONFLICT DO UPDATE
  # Update search vectors automatically

# Similar implementations for Knowledge and Development
```

### SQLite Backend (sqlite.nim)

```nim
type SqliteBrain* = object
  db: SqliteDatabase
  
# Implementations using SQLite FTS5
proc searchContent*(brain: SqliteBrain, query: string, contentTypes: seq[string] = @[], limit: int = 20): Future[seq[Content]] {.async.} =
  # Use FTS5 virtual tables
  # Apply contentTypes filter
  # Return results with FTS5 snippets
```

### Future Valkey Backend (valkey.nim)

```nim
# ValkeyBrain - supports Valkey, KeyDB, and other RESP-compatible databases
# Also compatible with proprietary RESP implementations for legacy systems
type ValkeyBrain* = object
  conn: ValkeyConnection

proc searchContent*(brain: ValkeyBrain, query: string, contentTypes: seq[string] = @[], limit: int = 20): Future[seq[Content]] {.async.} =
  # Use RediSearch or custom indexing strategy
  # Leverage Valkey's superior community-driven development
```

## Benefits

1. **Extensibility**: Users can import tekelili and define custom brain types easily
2. **Zero-Migration Types**: New content types added purely in code
3. **Shared Search**: All items in collection share FTS indices for cross-type search
4. **Type Safety**: Distinct types prevent mixing agent data with theme data
5. **Clean APIs**: `brain.searchAgents()` instead of `brain.searchContent(query, @["agent"])`
6. **Future-Proof**: Concept-based design supports dylib loading and advanced extensions

## Migration Plan

1. **Define BrainConcept and core types** in brain.nim
2. **Implement PostgreSQL backend** with core collection methods
3. **Add template-generated subtype methods** for type-safe access
4. **Update MCP layer** to use new brain API
5. **Test extensively** before removing old method-based system
6. **Implement SQLite backend** using same concept interface
7. **Add Valkey backend** for performance-critical deployments

## Files to Modify

- `src/brain/brain.nim` - Concept definition and templates
- `src/brain/pg/pg.nim` - PostgreSQL implementation  
- `src/brain/sqlite/sqlite.nim` - SQLite implementation
- `src/brain/factory.nim` - Update to return concept-satisfying types
- `src/mcp/*.nim` - Update MCP tools to use new brain API

## Testing Strategy

Create test suites that verify:
- All backends satisfy BrainConcept
- Type-safe methods work correctly
- Search functionality across collections
- Performance characteristics
- Migration from existing data

---

*This document establishes the foundation for the new brain architecture. Once implemented, it will enable the hello system and provide a clean, extensible foundation for tekelili's future growth.*