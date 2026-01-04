-- ============================================================
-- DEMO UD CONOCIMIENTO - RPC FUNCTIONS
-- ============================================================
-- Core functions for vector search and document management.
-- ============================================================

-- ============================================================
-- 1. MATCH CHUNKS BY UD (Filtered Vector Search)
-- ============================================================
-- Main RAG retrieval function filtered by documentation unit.
-- Uses cosine similarity with 3072-dimension embeddings.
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
)
LANGUAGE plpgsql
AS $$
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

COMMENT ON FUNCTION match_chunks_ud IS 'Semantic search within a specific UD, returns relevant chunks with metadata';

-- ============================================================
-- 2. GET DOCUMENT VERSIONS (Version Chain)
-- ============================================================
-- Returns all versions of a document by version_group_id.
CREATE OR REPLACE FUNCTION get_document_versions(p_version_group_id UUID)
RETURNS TABLE (
  id UUID,
  title TEXT,
  version TEXT,
  status TEXT,
  ingested_at TIMESTAMPTZ,
  is_current BOOLEAN
)
LANGUAGE plpgsql
AS $$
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

-- ============================================================
-- 3. GET DOCUMENT QUALITY SUMMARY
-- ============================================================
-- Returns aggregated quality status for a document.
CREATE OR REPLACE FUNCTION get_document_quality_summary(p_document_id UUID)
RETURNS TABLE (
  document_id UUID,
  total_checks INTEGER,
  passed_count INTEGER,
  warning_count INTEGER,
  error_count INTEGER,
  overall_status TEXT
)
LANGUAGE plpgsql
AS $$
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

-- ============================================================
-- 4. UPDATE DOCUMENT QUALITY STATUS (Trigger Helper)
-- ============================================================
-- Updates document quality_status based on quality_checks.
CREATE OR REPLACE FUNCTION update_document_quality_status()
RETURNS TRIGGER AS $$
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

-- ============================================================
-- 5. INCREMENT SOURCE DOCUMENT COUNT
-- ============================================================
-- Updates source documents_count when new document is added.
CREATE OR REPLACE FUNCTION update_source_document_count()
RETURNS TRIGGER AS $$
BEGIN
  IF TG_OP = 'INSERT' AND NEW.source_id IS NOT NULL THEN
    UPDATE ud_sources 
    SET documents_count = documents_count + 1
    WHERE id = NEW.source_id;
  ELSIF TG_OP = 'DELETE' AND OLD.source_id IS NOT NULL THEN
    UPDATE ud_sources 
    SET documents_count = documents_count - 1
    WHERE id = OLD.source_id;
  END IF;
  RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_update_source_count
  AFTER INSERT OR DELETE ON documents
  FOR EACH ROW EXECUTE FUNCTION update_source_document_count();

-- ============================================================
-- 6. GET UD STATISTICS
-- ============================================================
-- Returns summary statistics for a documentation unit.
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
)
LANGUAGE plpgsql
AS $$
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

COMMENT ON FUNCTION get_ud_statistics IS 'Dashboard statistics for a documentation unit';
