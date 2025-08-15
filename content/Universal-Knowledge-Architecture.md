# Universal Knowledge Architecture

## Overview

Tekelili uses a unified knowledge storage system that handles both static content packs and dynamic knowledge with a consistent search interface and permission model.

## Two-Tier Architecture

### 1. Content Pack System (Static)
- **Purpose**: Immutable content from packs (agents, scenarios, themes, etc.)
- **Tables**: `content_packs` + `content`
- **Permissions**: Public by design (part of content packs)
- **Search**: Full-text search across all content types

### 2. Knowledge System (Dynamic)
- **Purpose**: User-generated content, internal feeds, project docs, etc.
- **Tables**: `knowledge_packs` + `knowledge`
- **Permissions**: Privacy levels + agent-based permissions
- **Search**: Full-text search with permission filtering

## Knowledge System Schema

```sql
-- Knowledge pack registry (collections of related knowledge)
CREATE TABLE knowledge_packs (
    pack_id VARCHAR(255) PRIMARY KEY,
    name VARCHAR(500) NOT NULL,
    description TEXT,
    pack_type VARCHAR(50) NOT NULL,  -- 'project', 'feed', 'personal', 'company'
    privacy VARCHAR(20) DEFAULT 'private',  -- 'public', 'private', 'custom'
    permissions JSONB,  -- custom permissions when privacy = 'custom'
    metadata JSONB,     -- flexible pack-level metadata
    created_by VARCHAR(255),  -- agent that created this pack
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

-- Universal knowledge storage
CREATE TABLE knowledge (
    knowledge_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    pack_id VARCHAR(255) REFERENCES knowledge_packs(pack_id) ON DELETE CASCADE,
    knowledge_type VARCHAR(50) NOT NULL,  -- 'note', 'handoff', 'post', 'doc', etc.
    item_id VARCHAR(255),  -- optional specific id within pack
    title VARCHAR(500) NOT NULL,
    content_text TEXT,     -- markdown/text content
    content_json JSONB,    -- structured data
    metadata JSONB,        -- flexible item-level metadata
    
    -- Generic indexed fields for performance (customizable per knowledge_type)
    indexed_field_1 VARCHAR(255),  -- could be 'project_id', 'agent_id', etc.
    indexed_field_2 VARCHAR(255),  -- could be 'status', 'priority', etc.
    indexed_field_3 UUID,          -- could be 'assigned_to', 'parent_id', etc.
    indexed_field_4 TIMESTAMP,     -- could be 'due_date', 'published_at', etc.
    
    -- Permissions and privacy
    privacy VARCHAR(20) DEFAULT 'private',  -- 'public', 'private', 'custom'
    permissions JSONB,     -- custom permissions when privacy = 'custom'
    
    -- Search and audit
    search_vector TSVECTOR,  -- full-text search
    created_by VARCHAR(255) NOT NULL,  -- agent that created this
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);
```

## Privacy Levels

### Public
- **Visibility**: All agents can read
- **Use Case**: Company announcements, public documentation
- **Permission Check**: Always readable

### Private  
- **Visibility**: Creator + admin agents only
- **Use Case**: Personal notes, drafts
- **Permission Check**: `created_by = current_agent OR current_agent.is_admin`

### Custom
- **Visibility**: Defined by permissions JSONB
- **Use Case**: Team projects, specific agent groups
- **Permission Check**: Complex rules in permissions field

## Permission Model (Agent-Based)

```json
{
  "read": ["agent:shoggoths-team:ruby", "agent:*:admin"],
  "write": ["agent:shoggoths-team:ruby"],  
  "admin": ["agent:*:admin"],
  "teams": ["engineering", "design"],
  "exclude": ["agent:shoggoths-team:expired-yogurt-oracle"]
}
```

## Knowledge Types & Use Cases

### Internal Company Feed
- **knowledge_type**: `post`
- **pack_type**: `feed` 
- **Privacy**: Usually `public` or `custom`
- **Indexed Fields**: 
  - `indexed_field_1`: `channel` (e.g., 'engineering', 'random')
  - `indexed_field_2`: `post_type` (e.g., 'announcement', 'question', 'update')
  - `indexed_field_3`: `thread_parent_id` (for threading)
  - `indexed_field_4`: `published_at`

### Project Documentation
- **knowledge_type**: `doc`
- **pack_type**: `project`
- **Privacy**: Usually `custom` (team-based)
- **Indexed Fields**:
  - `indexed_field_1`: `project_id`
  - `indexed_field_2`: `doc_status` (draft, review, published)
  - `indexed_field_3`: `assigned_reviewer`
  - `indexed_field_4`: `due_date`

### Agent Handoffs  
- **knowledge_type**: `handoff`
- **pack_type**: `project` or `personal`
- **Privacy**: Usually `custom` (specific agents)
- **Indexed Fields**:
  - `indexed_field_1`: `from_agent`
  - `indexed_field_2`: `to_agent`
  - `indexed_field_3`: `handoff_status` (pending, accepted, completed)
  - `indexed_field_4`: `deadline`

### Personal Notes
- **knowledge_type**: `note`
- **pack_type**: `personal`
- **Privacy**: `private`
- **Indexed Fields**: Flexible per agent preference

## Unified Search Interface

### Search Across Everything
```nim
# Search both content packs AND knowledge with permissions
proc searchAll*(query: string, agentId: string, 
               contentTypes: seq[string] = @[],
               limit: int = 20): Future[seq[SearchResult]]
```

### Permission-Filtered Search
```sql
SELECT * FROM (
  -- Content pack search (always readable)
  SELECT 'content' as source, content_id as id, name as title, 
         content_text, content_json, search_vector, updated_at
  FROM content 
  WHERE search_vector @@ plainto_tsquery(?)
  
  UNION ALL
  
  -- Knowledge search (permission filtered)  
  SELECT 'knowledge' as source, knowledge_id as id, title,
         content_text, content_json, search_vector, updated_at
  FROM knowledge k
  WHERE search_vector @@ plainto_tsquery(?)
    AND (
      privacy = 'public' OR
      (privacy = 'private' AND created_by = ?) OR  
      (privacy = 'custom' AND check_permissions(permissions, ?))
    )
) ORDER BY ts_rank(search_vector, plainto_tsquery(?)) DESC
LIMIT ?;
```

## Migration Strategy

1. **Phase 1**: Implement content pack system (current)
2. **Phase 2**: Add knowledge system alongside
3. **Phase 3**: Migrate existing brain data to unified knowledge
4. **Phase 4**: Implement agent-based permissions
5. **Phase 5**: Add company feed and collaboration features

## Benefits

- **Unified Search**: One interface for all knowledge discovery
- **Flexible Schema**: JSONB + generic indexed fields adapt to any use case
- **Permission Control**: Agent-based access with privacy levels
- **Performance**: Strategic indexing on common query patterns
- **Extensible**: Easy to add new knowledge types without schema changes

## Example Queries

```sql
-- Find all handoffs assigned to me
SELECT * FROM knowledge 
WHERE knowledge_type = 'handoff' 
  AND indexed_field_2 = 'ruby-agent-id'
  AND indexed_field_3 = 'pending';

-- Search engineering team posts
SELECT * FROM knowledge k
JOIN knowledge_packs p ON k.pack_id = p.pack_id
WHERE p.pack_type = 'feed'
  AND k.indexed_field_1 = 'engineering'
  AND search_vector @@ plainto_tsquery('deployment');

-- Get all project docs I can read
SELECT * FROM knowledge
WHERE knowledge_type = 'doc'
  AND (privacy = 'public' OR 
       created_by = ? OR
       permissions->>'read' LIKE '%my-agent-id%');
```

This architecture provides the foundation for a truly collaborative AI agent platform with proper access controls and unified knowledge discovery.