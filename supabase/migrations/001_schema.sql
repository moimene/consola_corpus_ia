-- ============================================================
-- DEMO UD CONOCIMIENTO EUDI/eIDAS - DATABASE SCHEMA
-- ============================================================
-- This schema supports a governed Knowledge Documentation Unit
-- with document lifecycle, quality tracking, and audit trails.
-- Uses pgvector with 3072 dimensions for text-embedding-3-large.
-- ============================================================

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "vector";

-- ============================================================
-- 1. DOCUMENTATION UNITS (UD Container)
-- ============================================================
CREATE TABLE documentation_units (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  ud_type TEXT NOT NULL CHECK (ud_type IN ('knowledge', 'client', 'project')),
  domain TEXT, -- e.g., 'EUDI / eIDAS', 'Regulatorio digital'
  owner TEXT, -- Team or responsible party
  status TEXT NOT NULL CHECK (status IN ('active', 'archived')) DEFAULT 'active',
  description TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Add index for status filtering
CREATE INDEX idx_documentation_units_status ON documentation_units(status);

COMMENT ON TABLE documentation_units IS 'Container for governed knowledge units';
COMMENT ON COLUMN documentation_units.ud_type IS 'Type of unit: knowledge, client context, or project';

-- ============================================================
-- 2. UD SOURCES (Feed Configuration)
-- ============================================================
CREATE TABLE ud_sources (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  ud_id UUID NOT NULL REFERENCES documentation_units(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  source_type TEXT NOT NULL CHECK (source_type IN ('web', 'rss', 'github', 'manual', 'api')),
  url TEXT, -- Source URL (null for manual)
  schedule TEXT, -- Cron expression or 'manual'
  last_run_at TIMESTAMPTZ,
  last_hash TEXT, -- Content hash for change detection
  documents_count INTEGER DEFAULT 0,
  status TEXT NOT NULL CHECK (status IN ('active', 'paused', 'error')) DEFAULT 'active',
  error_message TEXT,
  config JSONB DEFAULT '{}', -- Additional source-specific config
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_ud_sources_ud_id ON ud_sources(ud_id);
CREATE INDEX idx_ud_sources_status ON ud_sources(status);

COMMENT ON TABLE ud_sources IS 'Feed sources for automated document ingestion';
COMMENT ON COLUMN ud_sources.schedule IS 'Cron expression (e.g., "0 0 * * 0" for weekly) or "manual"';
COMMENT ON COLUMN ud_sources.last_hash IS 'SHA-256 hash for content change detection';

-- ============================================================
-- 3. DOCUMENTS (Extended for UD Governance)
-- ============================================================
CREATE TABLE documents (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  ud_id UUID REFERENCES documentation_units(id) ON DELETE SET NULL,
  source_id UUID REFERENCES ud_sources(id) ON DELETE SET NULL,
  
  -- Core metadata
  title TEXT NOT NULL,
  category TEXT NOT NULL CHECK (category IN (
    'regulatory', 'technical', 'security', 'business', 'guidance', 'standard'
  )),
  subcategory TEXT, -- e.g., 'eIDAS', 'eIDAS2', 'EUDI', 'ARF'
  
  -- Versioning
  version TEXT DEFAULT '1.0',
  version_group_id UUID, -- Links versions of same document
  status TEXT NOT NULL CHECK (status IN ('active', 'superseded', 'draft', 'archived')) DEFAULT 'active',
  superseded_by UUID REFERENCES documents(id),
  
  -- Content
  content TEXT, -- Raw text content
  file_path TEXT, -- Storage path if file-based
  file_type TEXT, -- pdf, md, html, etc.
  content_hash TEXT, -- For deduplication
  
  -- Quality indicators
  quality_score DECIMAL(3,2) CHECK (quality_score >= 0 AND quality_score <= 1),
  quality_status TEXT CHECK (quality_status IN ('ok', 'warning', 'error')) DEFAULT 'ok',
  
  -- Timestamps
  ingested_at TIMESTAMPTZ DEFAULT NOW(),
  published_at TIMESTAMPTZ, -- Original publication date
  expires_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_documents_ud_id ON documents(ud_id);
CREATE INDEX idx_documents_source_id ON documents(source_id);
CREATE INDEX idx_documents_status ON documents(status);
CREATE INDEX idx_documents_category ON documents(category);
CREATE INDEX idx_documents_version_group ON documents(version_group_id);

COMMENT ON TABLE documents IS 'Governed documents with lifecycle and versioning';
COMMENT ON COLUMN documents.version_group_id IS 'Groups all versions of the same logical document';
COMMENT ON COLUMN documents.superseded_by IS 'Points to newer version if this is superseded';

-- ============================================================
-- 4. CHUNKS (Vector Storage with 3072 dimensions)
-- ============================================================
CREATE TABLE chunks (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  document_id UUID NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
  
  -- Content
  text TEXT NOT NULL,
  section TEXT, -- Section/chapter reference
  chunk_index INTEGER NOT NULL, -- Order within document
  
  -- Vector embedding (3072 dim for text-embedding-3-large)
  embedding VECTOR(3072),
  
  -- Metadata for retrieval
  tokens INTEGER,
  metadata JSONB DEFAULT '{}', -- Additional chunk metadata
  
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_chunks_document_id ON chunks(document_id);
-- CREATE INDEX idx_chunks_embedding ON chunks USING ivfflat (embedding vector_cosine_ops);
-- NOTE: Index disabled to avoid "ERROR: 54000: column cannot have more than 2000 dimensions".
-- Your pgvector version limits indexes to 2000 dims. Sequential scan is sufficient for the demo.

COMMENT ON TABLE chunks IS 'Vector-embedded document segments for RAG';
COMMENT ON COLUMN chunks.embedding IS 'OpenAI text-embedding-3-large (3072 dimensions)';

-- ============================================================
-- 5. QUALITY CHECKS (Document Health Tracking)
-- ============================================================
CREATE TABLE quality_checks (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  document_id UUID NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
  
  check_type TEXT NOT NULL CHECK (check_type IN (
    'ocr_quality', 'text_density', 'language_detection', 
    'structure_analysis', 'duplicate_detection', 'citation_validation'
  )),
  severity TEXT NOT NULL CHECK (severity IN ('info', 'warning', 'error')),
  status TEXT NOT NULL CHECK (status IN ('passed', 'failed', 'skipped')),
  
  message TEXT,
  details JSONB DEFAULT '{}', -- Check-specific details
  score DECIMAL(3,2), -- Optional numeric score
  
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_quality_checks_document_id ON quality_checks(document_id);
CREATE INDEX idx_quality_checks_severity ON quality_checks(severity);

COMMENT ON TABLE quality_checks IS 'Document quality validation results';

-- ============================================================
-- 6. QUERY AUDIT LOGS (Consultation Trail)
-- ============================================================
CREATE TABLE query_audit_logs (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  ud_id UUID REFERENCES documentation_units(id) ON DELETE SET NULL,
  
  -- Query details
  question TEXT NOT NULL,
  context TEXT, -- e.g., 'Trabajo interno / Compliance'
  
  -- Response
  response_summary TEXT,
  response_full JSONB, -- Full structured response
  
  -- Citations
  cited_documents JSONB DEFAULT '[]', -- Array of {doc_id, title, version, section}
  chunks_used INTEGER, -- Number of chunks retrieved
  
  -- Performance
  model_used TEXT, -- e.g., 'gpt-4.1'
  embedding_model TEXT, -- e.g., 'text-embedding-3-large'
  latency_ms INTEGER,
  
  -- Metadata
  user_id TEXT,
  session_id TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

CREATE INDEX idx_query_audit_logs_ud_id ON query_audit_logs(ud_id);
CREATE INDEX idx_query_audit_logs_created_at ON query_audit_logs(created_at DESC);

COMMENT ON TABLE query_audit_logs IS 'Audit trail for all Q&A consultations';

-- ============================================================
-- 7. UPDATE TRIGGERS
-- ============================================================
CREATE OR REPLACE FUNCTION update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_documentation_units_updated
  BEFORE UPDATE ON documentation_units
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER trigger_ud_sources_updated
  BEFORE UPDATE ON ud_sources
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER trigger_documents_updated
  BEFORE UPDATE ON documents
  FOR EACH ROW EXECUTE FUNCTION update_updated_at();
