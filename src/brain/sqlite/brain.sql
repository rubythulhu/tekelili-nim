-- SQLite Brain Schema
-- Unified content architecture with FTS5 full-text search

-- Content packs table
CREATE TABLE IF NOT EXISTS content_packs (
    pack_id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    version TEXT NOT NULL DEFAULT '1.0.0',
    description TEXT,
    pack_type TEXT NOT NULL,
    author TEXT,
    metadata TEXT DEFAULT '{}',
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Unified content table
CREATE TABLE IF NOT EXISTS content (
    content_id TEXT PRIMARY KEY,
    pack_id TEXT NOT NULL REFERENCES content_packs(pack_id) ON DELETE CASCADE,
    content_type TEXT NOT NULL,
    item_id TEXT NOT NULL,
    title TEXT NOT NULL,
    content_text TEXT,
    content_json TEXT,
    metadata TEXT DEFAULT '{}',
    status TEXT DEFAULT 'active',
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Projects for organizing work and knowledge
CREATE TABLE IF NOT EXISTS projects (
    project_id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT,
    parent_project_id TEXT REFERENCES projects(project_id) ON DELETE SET NULL,
    metadata TEXT DEFAULT '{}',
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Agent development tracking
CREATE TABLE IF NOT EXISTS developments (
    development_id TEXT PRIMARY KEY,
    agent_id TEXT NOT NULL,
    development_type TEXT NOT NULL CHECK (development_type IN ('trait', 'accomplishment', 'accolade', 'award')),
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    metadata TEXT DEFAULT '{}',
    shift_id TEXT,
    project_id TEXT REFERENCES projects(project_id) ON DELETE SET NULL,
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Knowledge system with privacy controls
CREATE TABLE IF NOT EXISTS knowledge (
    knowledge_id TEXT PRIMARY KEY,
    title TEXT NOT NULL,
    content TEXT NOT NULL,
    knowledge_type TEXT NOT NULL,
    privacy_level TEXT NOT NULL DEFAULT 'public' CHECK (privacy_level IN ('public', 'private', 'custom')),
    tags TEXT DEFAULT '[]',
    metadata TEXT DEFAULT '{}',
    agent_id TEXT,
    shift_id TEXT,
    project_id TEXT REFERENCES projects(project_id) ON DELETE SET NULL,
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Work shifts tracking
CREATE TABLE IF NOT EXISTS shifts (
    shift_id TEXT PRIMARY KEY,
    agent_id TEXT NOT NULL,
    project_id TEXT REFERENCES projects(project_id) ON DELETE SET NULL,
    shift_log_id TEXT REFERENCES knowledge(knowledge_id) ON DELETE SET NULL,
    start_time TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    end_time TEXT,
    metadata TEXT DEFAULT '{}'
);

-- Human users
CREATE TABLE IF NOT EXISTS humans (
    human_id TEXT PRIMARY KEY,
    name TEXT,
    email TEXT,
    metadata TEXT DEFAULT '{}',
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Continuation tokens for sign-in workflow
CREATE TABLE IF NOT EXISTS continuation_tokens (
    token TEXT PRIMARY KEY,
    content_id TEXT NOT NULL,
    content_type TEXT NOT NULL CHECK (content_type IN ('agent', 'scenario')),
    param_prompts TEXT NOT NULL DEFAULT '{}',
    human_id TEXT,
    metadata TEXT DEFAULT '{}',
    created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
    expires_at TEXT NOT NULL
);

-- Indexes for performance
CREATE INDEX IF NOT EXISTS idx_content_pack_id ON content(pack_id);
CREATE INDEX IF NOT EXISTS idx_content_type ON content(content_type);
CREATE INDEX IF NOT EXISTS idx_content_status ON content(status);
CREATE INDEX IF NOT EXISTS idx_content_item_id ON content(item_id);
CREATE INDEX IF NOT EXISTS idx_content_title ON content(title);

CREATE INDEX IF NOT EXISTS idx_projects_parent ON projects(parent_project_id);
CREATE INDEX IF NOT EXISTS idx_projects_name ON projects(name);

CREATE INDEX IF NOT EXISTS idx_developments_agent_id ON developments(agent_id);
CREATE INDEX IF NOT EXISTS idx_developments_type ON developments(development_type);
CREATE INDEX IF NOT EXISTS idx_developments_shift_id ON developments(shift_id);
CREATE INDEX IF NOT EXISTS idx_developments_project_id ON developments(project_id);

CREATE INDEX IF NOT EXISTS idx_knowledge_type ON knowledge(knowledge_type);
CREATE INDEX IF NOT EXISTS idx_knowledge_privacy ON knowledge(privacy_level);
CREATE INDEX IF NOT EXISTS idx_knowledge_agent_id ON knowledge(agent_id);
CREATE INDEX IF NOT EXISTS idx_knowledge_shift_id ON knowledge(shift_id);
CREATE INDEX IF NOT EXISTS idx_knowledge_project_id ON knowledge(project_id);

CREATE INDEX IF NOT EXISTS idx_shifts_agent_id ON shifts(agent_id);
CREATE INDEX IF NOT EXISTS idx_shifts_project_id ON shifts(project_id);
CREATE INDEX IF NOT EXISTS idx_shifts_start_time ON shifts(start_time);

CREATE INDEX IF NOT EXISTS idx_humans_name ON humans(name);
CREATE INDEX IF NOT EXISTS idx_humans_email ON humans(email);

CREATE INDEX IF NOT EXISTS idx_continuation_tokens_expires_at ON continuation_tokens(expires_at);
CREATE INDEX IF NOT EXISTS idx_continuation_tokens_content_id ON continuation_tokens(content_id);

-- Full-text search using FTS5
CREATE VIRTUAL TABLE IF NOT EXISTS content_fts USING fts5(
    content_id,
    title,
    content_text,
    content='content',
    content_rowid='rowid'
);

-- Trigger to keep FTS5 in sync
CREATE TRIGGER IF NOT EXISTS content_fts_insert AFTER INSERT ON content BEGIN
    INSERT INTO content_fts(content_id, title, content_text)
    VALUES (new.content_id, new.title, COALESCE(new.content_text, '') || ' ' || COALESCE(new.content_json, ''));
END;

CREATE TRIGGER IF NOT EXISTS content_fts_update AFTER UPDATE ON content BEGIN
    UPDATE content_fts 
    SET title = new.title,
        content_text = COALESCE(new.content_text, '') || ' ' || COALESCE(new.content_json, '')
    WHERE content_id = new.content_id;
END;

CREATE TRIGGER IF NOT EXISTS content_fts_delete AFTER DELETE ON content BEGIN
    DELETE FROM content_fts WHERE content_id = old.content_id;
END;