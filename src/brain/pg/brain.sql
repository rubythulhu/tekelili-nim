-- Tekelili Brain PostgreSQL Schema
-- Unified content storage architecture with search support

-- Content pack registry
CREATE TABLE IF NOT EXISTS content_packs (
    pack_id VARCHAR(255) PRIMARY KEY,
    name VARCHAR(500) NOT NULL,
    version VARCHAR(50) NOT NULL DEFAULT '1.0.0',
    description TEXT,
    pack_type VARCHAR(50) NOT NULL,  -- 'agents', 'scenarios', 'expertises', 'themes', 'vocabs'
    author VARCHAR(500),
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_content_packs_type ON content_packs(pack_type);
CREATE INDEX IF NOT EXISTS idx_content_packs_author ON content_packs(author);

-- Unified content storage
CREATE TABLE IF NOT EXISTS content (
    content_id VARCHAR(512) PRIMARY KEY,    -- pack_id:type:item_id format
    pack_id VARCHAR(255) NOT NULL REFERENCES content_packs(pack_id) ON DELETE CASCADE,
    content_type VARCHAR(50) NOT NULL,      -- 'agent', 'scenario', 'expertise', 'theme', 'vocab'
    item_id VARCHAR(255) NOT NULL,          -- item id within pack
    title VARCHAR(500) NOT NULL,            -- display name
    content_text TEXT,                      -- markdown content (agents, scenarios, expertises)
    content_json JSONB,                     -- structured data (themes, vocabs)
    metadata JSONB DEFAULT '{}',            -- flexible item-level metadata
    status VARCHAR(50) DEFAULT 'active',    -- 'employed'/'available'/'retired' for agents; 'active'/'inactive' for others
    search_vector TSVECTOR,                 -- full-text search index
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_content_pack_id ON content(pack_id);
CREATE INDEX IF NOT EXISTS idx_content_type ON content(content_type);
CREATE INDEX IF NOT EXISTS idx_content_status ON content(status);
CREATE INDEX IF NOT EXISTS idx_content_item_id ON content(item_id);
CREATE INDEX IF NOT EXISTS idx_content_title ON content(title);
CREATE INDEX IF NOT EXISTS idx_content_search ON content USING GIN(search_vector);

-- Function to update search vector
CREATE OR REPLACE FUNCTION update_content_search_vector() RETURNS TRIGGER AS $$
BEGIN
  NEW.search_vector := to_tsvector('english', 
    COALESCE(NEW.title, '') || ' ' || 
    COALESCE(NEW.content_text, '') || ' ' || 
    COALESCE(NEW.content_json::text, '')
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to automatically update search vector
CREATE TRIGGER content_search_vector_update 
    BEFORE INSERT OR UPDATE ON content 
    FOR EACH ROW EXECUTE FUNCTION update_content_search_vector();

-- Convenient views for each content type
CREATE OR REPLACE VIEW agents AS
SELECT 
    content_id,
    item_id as agent_id,
    pack_id,
    title as name,
    metadata->>'short_name' as short_name,
    content_text as content,
    status,
    created_at,
    updated_at
FROM content 
WHERE content_type = 'agent';

CREATE OR REPLACE VIEW scenarios AS
SELECT 
    content_id,
    item_id as scenario_id,
    pack_id,
    title as name,
    COALESCE(metadata->>'character_count', '1') as character_count,
    content_text as content,
    status,
    created_at,
    updated_at
FROM content 
WHERE content_type = 'scenario';

CREATE OR REPLACE VIEW expertises AS
SELECT 
    content_id,
    item_id as expertise_id,
    pack_id,
    title as name,
    content_text as content,
    status,
    created_at,
    updated_at
FROM content 
WHERE content_type = 'expertise';

CREATE OR REPLACE VIEW themes AS
SELECT 
    content_id,
    item_id as theme_id,
    pack_id,
    title as name,
    content_json as theme_data,
    status,
    created_at,
    updated_at
FROM content 
WHERE content_type = 'theme';

CREATE OR REPLACE VIEW vocabs AS
SELECT 
    content_id,
    item_id as vocab_id,
    pack_id,
    title as name,
    content_json as vocab_data,
    status,
    created_at,
    updated_at
FROM content 
WHERE content_type = 'vocab';

-- Projects for organizing work and knowledge
CREATE TABLE IF NOT EXISTS projects (
    project_id VARCHAR(255) PRIMARY KEY,
    name VARCHAR(500) NOT NULL,
    description TEXT,
    parent_project_id VARCHAR(255) REFERENCES projects(project_id) ON DELETE SET NULL,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_projects_parent ON projects(parent_project_id);
CREATE INDEX IF NOT EXISTS idx_projects_name ON projects(name);

-- Agent development tracking
CREATE TABLE IF NOT EXISTS developments (
    development_id VARCHAR(512) PRIMARY KEY,
    agent_id VARCHAR(255) NOT NULL,
    development_type VARCHAR(50) NOT NULL CHECK (development_type IN ('trait', 'accomplishment', 'accolade', 'award')),
    title VARCHAR(500) NOT NULL,
    description TEXT NOT NULL,
    metadata JSONB DEFAULT '{}',
    shift_id VARCHAR(255),
    project_id VARCHAR(255) REFERENCES projects(project_id) ON DELETE SET NULL,
    created_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_developments_agent_id ON developments(agent_id);
CREATE INDEX IF NOT EXISTS idx_developments_type ON developments(development_type);
CREATE INDEX IF NOT EXISTS idx_developments_shift_id ON developments(shift_id);
CREATE INDEX IF NOT EXISTS idx_developments_project_id ON developments(project_id);

-- Trigger to auto-generate development IDs
CREATE OR REPLACE FUNCTION generate_development_id() RETURNS TRIGGER AS $$
BEGIN
  IF NEW.development_id IS NULL OR NEW.development_id = '' THEN
    NEW.development_id := gen_random_uuid()::text;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER development_id_trigger 
    BEFORE INSERT ON developments 
    FOR EACH ROW EXECUTE FUNCTION generate_development_id();

-- Knowledge system for agent-created content
CREATE TABLE IF NOT EXISTS knowledge (
    knowledge_id VARCHAR(512) PRIMARY KEY,
    title VARCHAR(500) NOT NULL,
    content TEXT NOT NULL,
    knowledge_type VARCHAR(50) NOT NULL,    -- 'note', 'handoff', 'shift_log', 'doc', etc.
    privacy_level VARCHAR(20) NOT NULL DEFAULT 'public' CHECK (privacy_level IN ('public', 'private', 'custom')),
    tags TEXT[] DEFAULT '{}',
    metadata JSONB DEFAULT '{}',
    agent_id VARCHAR(255),                  -- agent who created this knowledge
    shift_id VARCHAR(255),                  -- shift this was created during
    project_id VARCHAR(255) REFERENCES projects(project_id) ON DELETE SET NULL,
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_knowledge_type ON knowledge(knowledge_type);
CREATE INDEX IF NOT EXISTS idx_knowledge_privacy ON knowledge(privacy_level);
CREATE INDEX IF NOT EXISTS idx_knowledge_agent_id ON knowledge(agent_id);
CREATE INDEX IF NOT EXISTS idx_knowledge_shift_id ON knowledge(shift_id);
CREATE INDEX IF NOT EXISTS idx_knowledge_project_id ON knowledge(project_id);
CREATE INDEX IF NOT EXISTS idx_knowledge_tags ON knowledge USING GIN(tags);

-- Work shifts tracking
CREATE TABLE IF NOT EXISTS shifts (
    shift_id VARCHAR(255) PRIMARY KEY,
    agent_id VARCHAR(255) NOT NULL,
    project_id VARCHAR(255) REFERENCES projects(project_id) ON DELETE SET NULL,
    shift_log_id VARCHAR(512) REFERENCES knowledge(knowledge_id) ON DELETE SET NULL,
    start_time TIMESTAMP NOT NULL DEFAULT NOW(),
    end_time TIMESTAMP,
    metadata JSONB DEFAULT '{}'
);

CREATE INDEX IF NOT EXISTS idx_shifts_agent_id ON shifts(agent_id);
CREATE INDEX IF NOT EXISTS idx_shifts_project_id ON shifts(project_id);
CREATE INDEX IF NOT EXISTS idx_shifts_start_time ON shifts(start_time);

-- Human users
CREATE TABLE IF NOT EXISTS humans (
    human_id VARCHAR(255) PRIMARY KEY,
    name VARCHAR(500),
    email VARCHAR(500),
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMP NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_humans_name ON humans(name);
CREATE INDEX IF NOT EXISTS idx_humans_email ON humans(email);

-- Continuation tokens for sign-in workflow
CREATE TABLE IF NOT EXISTS continuation_tokens (
    token VARCHAR(16) PRIMARY KEY,
    content_id VARCHAR(255) NOT NULL,
    content_type VARCHAR(20) NOT NULL CHECK (content_type IN ('agent', 'scenario')),
    param_prompts JSONB NOT NULL DEFAULT '{}',
    human_id VARCHAR(255),
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP NOT NULL DEFAULT NOW(),
    expires_at TIMESTAMP NOT NULL
);

CREATE INDEX IF NOT EXISTS idx_continuation_tokens_expires_at ON continuation_tokens(expires_at);
CREATE INDEX IF NOT EXISTS idx_continuation_tokens_content_id ON continuation_tokens(content_id);

-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Apply trigger to tables with updated_at
CREATE TRIGGER update_content_packs_updated_at BEFORE UPDATE ON content_packs FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_content_updated_at BEFORE UPDATE ON content FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_projects_updated_at BEFORE UPDATE ON projects FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_knowledge_updated_at BEFORE UPDATE ON knowledge FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
CREATE TRIGGER update_humans_updated_at BEFORE UPDATE ON humans FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();