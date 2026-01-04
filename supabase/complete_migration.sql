-- ============================================================
-- DEMO UD CONOCIMIENTO EUDI/eIDAS - COMPLETE MIGRATION
-- ============================================================
-- Generated for Project: https://giucvnbexcyjymlklzwx.supabase.co
-- Contains:
-- 1. Schema (Tables & Extensions)
-- 2. Functions (RPCs)
-- 3. Seed Data (Demo Content)
-- 4. Security (RLS Policies)
-- ============================================================

-- TRANSACTION START
BEGIN;

-- ============================================================
-- PART 0: CLEANUP (RESET)
-- ============================================================
-- WARNING: This will delete all data in the demo tables.
DROP TABLE IF EXISTS query_audit_logs CASCADE;
DROP TABLE IF EXISTS quality_checks CASCADE;
DROP TABLE IF EXISTS chunks CASCADE;
DROP TABLE IF EXISTS documents CASCADE;
DROP TABLE IF EXISTS ud_sources CASCADE;
DROP TABLE IF EXISTS documentation_units CASCADE;

-- ============================================================
-- PART 1: SCHEMA
-- ============================================================
-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "vector";

-- 1. DOCUMENTATION UNITS
CREATE TABLE documentation_units (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name TEXT NOT NULL,
  ud_type TEXT NOT NULL CHECK (ud_type IN ('knowledge', 'client', 'project')),
  domain TEXT,
  owner TEXT,
  status TEXT NOT NULL CHECK (status IN ('active', 'archived')) DEFAULT 'active',
  description TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_documentation_units_status ON documentation_units(status);

-- 2. UD SOURCES
CREATE TABLE ud_sources (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  ud_id UUID NOT NULL REFERENCES documentation_units(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  source_type TEXT NOT NULL CHECK (source_type IN ('web', 'rss', 'github', 'manual', 'api')),
  url TEXT,
  schedule TEXT,
  last_run_at TIMESTAMPTZ,
  last_hash TEXT,
  documents_count INTEGER DEFAULT 0,
  status TEXT NOT NULL CHECK (status IN ('active', 'paused', 'error')) DEFAULT 'active',
  error_message TEXT,
  config JSONB DEFAULT '{}',
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_ud_sources_ud_id ON ud_sources(ud_id);
CREATE INDEX idx_ud_sources_status ON ud_sources(status);

-- 3. DOCUMENTS
CREATE TABLE documents (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  ud_id UUID REFERENCES documentation_units(id) ON DELETE SET NULL,
  source_id UUID REFERENCES ud_sources(id) ON DELETE SET NULL,
  title TEXT NOT NULL,
  category TEXT NOT NULL CHECK (category IN ('regulatory', 'technical', 'security', 'business', 'guidance', 'standard')),
  subcategory TEXT,
  version TEXT DEFAULT '1.0',
  version_group_id UUID,
  status TEXT NOT NULL CHECK (status IN ('active', 'superseded', 'draft', 'archived')) DEFAULT 'active',
  superseded_by UUID REFERENCES documents(id),
  content TEXT,
  file_path TEXT,
  file_type TEXT,
  content_hash TEXT,
  quality_score DECIMAL(3,2) CHECK (quality_score >= 0 AND quality_score <= 1),
  quality_status TEXT CHECK (quality_status IN ('ok', 'warning', 'error')) DEFAULT 'ok',
  ingested_at TIMESTAMPTZ DEFAULT NOW(),
  published_at TIMESTAMPTZ,
  expires_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_documents_ud_id ON documents(ud_id);
CREATE INDEX idx_documents_status ON documents(status);
CREATE INDEX idx_documents_category ON documents(category);
CREATE INDEX idx_documents_version_group ON documents(version_group_id);

-- 4. CHUNKS
CREATE TABLE chunks (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  document_id UUID NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
  text TEXT NOT NULL,
  section TEXT,
  chunk_index INTEGER NOT NULL,
  embedding VECTOR(3072),
  tokens INTEGER,
  metadata JSONB DEFAULT '{}',
  created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_chunks_document_id ON chunks(document_id);
-- INDEX DISABLED due to dimension limit (2000) vs 3072
-- CREATE INDEX idx_chunks_embedding ON chunks USING ivfflat (embedding vector_cosine_ops);

-- 5. QUALITY CHECKS
CREATE TABLE quality_checks (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  document_id UUID NOT NULL REFERENCES documents(id) ON DELETE CASCADE,
  check_type TEXT NOT NULL CHECK (check_type IN ('ocr_quality', 'text_density', 'language_detection', 'structure_analysis', 'duplicate_detection', 'citation_validation')),
  severity TEXT NOT NULL CHECK (severity IN ('info', 'warning', 'error')),
  status TEXT NOT NULL CHECK (status IN ('passed', 'failed', 'skipped')),
  message TEXT,
  details JSONB DEFAULT '{}',
  score DECIMAL(3,2),
  created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_quality_checks_document_id ON quality_checks(document_id);

-- 6. QUERY AUDIT LOGS
CREATE TABLE query_audit_logs (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  ud_id UUID REFERENCES documentation_units(id) ON DELETE SET NULL,
  question TEXT NOT NULL,
  context TEXT,
  response_summary TEXT,
  response_full JSONB,
  cited_documents JSONB DEFAULT '[]',
  chunks_used INTEGER,
  model_used TEXT,
  embedding_model TEXT,
  latency_ms INTEGER,
  user_id TEXT,
  session_id TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);
CREATE INDEX idx_query_audit_logs_ud_id ON query_audit_logs(ud_id);
CREATE INDEX idx_query_audit_logs_created_at ON query_audit_logs(created_at DESC);

-- 7. UPDATE TRIGGERS
CREATE OR REPLACE FUNCTION update_updated_at() RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_documentation_units_updated BEFORE UPDATE ON documentation_units FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trigger_ud_sources_updated BEFORE UPDATE ON ud_sources FOR EACH ROW EXECUTE FUNCTION update_updated_at();
CREATE TRIGGER trigger_documents_updated BEFORE UPDATE ON documents FOR EACH ROW EXECUTE FUNCTION update_updated_at();

-- ============================================================
-- PART 2: FUNCTIONS
-- ============================================================

-- match_chunks_ud
CREATE OR REPLACE FUNCTION match_chunks_ud(
  query_embedding VECTOR(3072),
  p_ud_id UUID,
  match_count INT DEFAULT 20,
  filter_category TEXT DEFAULT NULL,
  min_similarity FLOAT DEFAULT 0.5
)
RETURNS TABLE (
  chunk_id UUID,
  document_id UUID,
  title TEXT,
  section TEXT,
  content TEXT,
  category TEXT,
  version TEXT,
  similarity FLOAT
) LANGUAGE plpgsql AS $$
BEGIN
  RETURN QUERY
  SELECT
    c.id AS chunk_id,
    d.id AS document_id,
    d.title,
    c.section,
    c.text AS content,
    d.category,
    d.version,
    1 - (c.embedding <=> query_embedding) AS similarity
  FROM chunks c
  JOIN documents d ON c.document_id = d.id
  WHERE 
    d.ud_id = p_ud_id
    AND d.status = 'active'
    AND c.embedding IS NOT NULL
    AND (filter_category IS NULL OR d.category = filter_category)
    AND 1 - (c.embedding <=> query_embedding) >= min_similarity
  ORDER BY c.embedding <=> query_embedding
  LIMIT match_count;
END;
$$;

-- get_document_versions
CREATE OR REPLACE FUNCTION get_document_versions(p_version_group_id UUID)
RETURNS TABLE (
  id UUID,
  title TEXT,
  version TEXT,
  status TEXT,
  ingested_at TIMESTAMPTZ,
  is_current BOOLEAN
) LANGUAGE plpgsql AS $$
BEGIN
  RETURN QUERY
  SELECT
    d.id,
    d.title,
    d.version,
    d.status,
    d.ingested_at,
    (d.status = 'active') AS is_current
  FROM documents d
  WHERE d.version_group_id = p_version_group_id
  ORDER BY d.ingested_at DESC;
END;
$$;

-- get_document_quality_summary
CREATE OR REPLACE FUNCTION get_document_quality_summary(p_document_id UUID)
RETURNS TABLE (
  document_id UUID,
  total_checks INTEGER,
  passed_count INTEGER,
  warning_count INTEGER,
  error_count INTEGER,
  overall_status TEXT
) LANGUAGE plpgsql AS $$
BEGIN
  RETURN QUERY
  SELECT
    p_document_id AS document_id,
    COUNT(*)::INTEGER AS total_checks,
    COUNT(*) FILTER (WHERE qc.status = 'passed')::INTEGER AS passed_count,
    COUNT(*) FILTER (WHERE qc.severity = 'warning')::INTEGER AS warning_count,
    COUNT(*) FILTER (WHERE qc.severity = 'error')::INTEGER AS error_count,
    CASE
      WHEN COUNT(*) FILTER (WHERE qc.severity = 'error') > 0 THEN 'error'
      WHEN COUNT(*) FILTER (WHERE qc.severity = 'warning') > 0 THEN 'warning'
      ELSE 'ok'
    END AS overall_status
  FROM quality_checks qc
  WHERE qc.document_id = p_document_id;
END;
$$;

-- update_document_quality_status trigger
CREATE OR REPLACE FUNCTION update_document_quality_status() RETURNS TRIGGER AS $$
DECLARE
  new_status TEXT;
BEGIN
  SELECT 
    CASE
      WHEN COUNT(*) FILTER (WHERE severity = 'error') > 0 THEN 'error'
      WHEN COUNT(*) FILTER (WHERE severity = 'warning') > 0 THEN 'warning'
      ELSE 'ok'
    END INTO new_status
  FROM quality_checks
  WHERE document_id = NEW.document_id;
  
  UPDATE documents 
  SET quality_status = new_status
  WHERE id = NEW.document_id;
  
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_document_quality
  AFTER INSERT OR UPDATE OR DELETE ON quality_checks
  FOR EACH ROW EXECUTE FUNCTION update_document_quality_status();

-- update_source_document_count trigger
CREATE OR REPLACE FUNCTION update_source_document_count() RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' AND NEW.source_id IS NOT NULL THEN
    UPDATE ud_sources SET documents_count = documents_count + 1 WHERE id = NEW.source_id;
  ELSIF TG_OP = 'DELETE' AND OLD.source_id IS NOT NULL THEN
    UPDATE ud_sources SET documents_count = documents_count - 1 WHERE id = OLD.source_id;
  END IF;
  RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_source_count
  AFTER INSERT OR DELETE ON documents
  FOR EACH ROW EXECUTE FUNCTION update_source_document_count();

-- get_ud_statistics
CREATE OR REPLACE FUNCTION get_ud_statistics(p_ud_id UUID)
RETURNS TABLE (
  ud_id UUID,
  total_documents INTEGER,
  active_documents INTEGER,
  total_chunks INTEGER,
  total_sources INTEGER,
  active_sources INTEGER,
  total_queries INTEGER,
  last_query_at TIMESTAMPTZ
) LANGUAGE plpgsql AS $$
BEGIN
  RETURN QUERY
  SELECT
    p_ud_id AS ud_id,
    (SELECT COUNT(*)::INTEGER FROM documents WHERE ud_id = p_ud_id) AS total_documents,
    (SELECT COUNT(*)::INTEGER FROM documents WHERE ud_id = p_ud_id AND status = 'active') AS active_documents,
    (SELECT COUNT(*)::INTEGER FROM chunks c JOIN documents d ON c.document_id = d.id WHERE d.ud_id = p_ud_id) AS total_chunks,
    (SELECT COUNT(*)::INTEGER FROM ud_sources WHERE ud_id = p_ud_id) AS total_sources,
    (SELECT COUNT(*)::INTEGER FROM ud_sources WHERE ud_id = p_ud_id AND status = 'active') AS active_sources,
    (SELECT COUNT(*)::INTEGER FROM query_audit_logs WHERE ud_id = p_ud_id) AS total_queries,
    (SELECT MAX(created_at) FROM query_audit_logs WHERE ud_id = p_ud_id) AS last_query_at;
END;
$$;

-- ============================================================
-- PART 3: SEED DATA
-- ============================================================

-- Documentation Unit
INSERT INTO documentation_units (id, name, ud_type, domain, owner, status, description)
VALUES ('a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d', 'EUDI Wallet & eIDAS', 'knowledge', 'Regulatorio digital / Identidad Europea', 'Equipo Legal Digital', 'active', 'Unidad documental de conocimiento sobre el marco regulatorio EUDI Wallet, eIDAS y eIDAS2.');

-- Sources
INSERT INTO ud_sources (id, ud_id, name, source_type, url, schedule, status, config) VALUES 
('f1e2d3c4-b5a6-4987-8765-4321fedcba09', 'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d', 'EUR-Lex eIDAS Regulations', 'web', 'https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX%3A32024R1183', '0 0 * * 0', 'active', '{"keywords": ["eIDAS", "EUDI Wallet", "2024/1183"], "language": "EN"}'),
('e2d3c4b5-a6f7-4876-9654-3210fedcba08', 'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d', 'EC Digital Identity Portal', 'web', 'https://ec.europa.eu/digital-building-blocks/sites/display/EUDIGITALIDENTITYWALLET', '0 0 * * 1', 'active', '{"section": "EUDI Wallet Reference", "includeSubpages": true}'),
('d3c4b5a6-f7e8-4765-8543-2109fedcba07', 'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d', 'GitHub ARF Repository', 'github', 'https://github.com/eu-digital-identity-wallet/eudi-doc-architecture-and-reference-framework', '0 */6 * * *', 'active', '{"branch": "main", "paths": ["arf.md", "docs/"], "watchReleases": true}'),
('c4b5a6f7-e8d9-4654-7432-1098fedcba06', 'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d', 'Documentación Interna', 'manual', NULL, 'manual', 'active', '{"allowedFormats": ["pdf", "md", "docx"], "requireApproval": true}');

-- Documents (Sample)
INSERT INTO documents (id, ud_id, source_id, title, category, subcategory, version, version_group_id, status, quality_score, quality_status, published_at) VALUES
('11111111-1111-4111-8111-111111111111', 'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d', 'f1e2d3c4-b5a6-4987-8765-4321fedcba09', 'Regulation (EU) 2024/1183 - eIDAS2', 'regulatory', 'eIDAS2', '1.0', 'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee', 'active', 0.95, 'ok', '2024-04-11'),
('33333333-3333-4333-8333-333333333333', 'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d', 'd3c4b5a6-f7e8-4765-8543-2109fedcba07', 'Architecture and Reference Framework (ARF)', 'technical', 'ARF', '1.5.0', 'bbbbbbbb-cccc-4ddd-8eee-ffffffffffff', 'active', 0.92, 'ok', '2024-06-15');

-- ============================================================
-- PART 4: SECURITY (RLS)
-- ============================================================

-- Enable RLS
ALTER TABLE documentation_units ENABLE ROW LEVEL SECURITY;
ALTER TABLE ud_sources ENABLE ROW LEVEL SECURITY;
ALTER TABLE documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE chunks ENABLE ROW LEVEL SECURITY;
ALTER TABLE quality_checks ENABLE ROW LEVEL SECURITY;
ALTER TABLE query_audit_logs ENABLE ROW LEVEL SECURITY;

-- Policies (Service Role Write / Public Read)
CREATE POLICY "Public Read Access" ON documentation_units FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Service Role Full Access" ON documentation_units FOR ALL TO service_role USING (true) WITH CHECK (true);

CREATE POLICY "Public Read Access" ON ud_sources FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Service Role Full Access" ON ud_sources FOR ALL TO service_role USING (true) WITH CHECK (true);

CREATE POLICY "Public Read Access" ON documents FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Service Role Full Access" ON documents FOR ALL TO service_role USING (true) WITH CHECK (true);

CREATE POLICY "Public Read Access" ON chunks FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Service Role Full Access" ON chunks FOR ALL TO service_role USING (true) WITH CHECK (true);

CREATE POLICY "Public Read Access" ON quality_checks FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Service Role Full Access" ON quality_checks FOR ALL TO service_role USING (true) WITH CHECK (true);

CREATE POLICY "Public Read Access" ON query_audit_logs FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY "Service Role Full Access" ON query_audit_logs FOR ALL TO service_role USING (true) WITH CHECK (true);

COMMIT;
-- END TRANSACTION
