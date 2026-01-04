-- ============================================================
-- DEMO UD CONOCIMIENTO - SECURITY POLICIES (RLS)
-- ============================================================
-- Implements the "Service Role Write / Public Read" pattern
-- compatible with n8n ingestion and Demo UI visualization.
-- ============================================================

-- 1. ENABLE ROW LEVEL SECURITY
-- ============================================================
ALTER TABLE documentation_units ENABLE ROW LEVEL SECURITY;
ALTER TABLE ud_sources ENABLE ROW LEVEL SECURITY;
ALTER TABLE documents ENABLE ROW LEVEL SECURITY;
ALTER TABLE chunks ENABLE ROW LEVEL SECURITY;
ALTER TABLE quality_checks ENABLE ROW LEVEL SECURITY;
ALTER TABLE query_audit_logs ENABLE ROW LEVEL SECURITY;

-- 2. DEFINE POLICIES
-- ============================================================

-- DOCUMENTATION UNITS
-- Read: Public (Demo UI needs to list UDs)
CREATE POLICY "Public Read Access" ON documentation_units
  FOR SELECT TO anon, authenticated USING (true);

-- Write: Service Role Only (Admin/n8n)
CREATE POLICY "Service Role Full Access" ON documentation_units
  FOR ALL TO service_role USING (true) WITH CHECK (true);


-- UD SOURCES
-- Read: Public (Demo UI to show sources)
CREATE POLICY "Public Read Access" ON ud_sources
  FOR SELECT TO anon, authenticated USING (true);

-- Write: Service Role Only (n8n Ingestion)
CREATE POLICY "Service Role Full Access" ON ud_sources
  FOR ALL TO service_role USING (true) WITH CHECK (true);


-- DOCUMENTS
-- Read: Public (Demo UI to show knowledge base)
CREATE POLICY "Public Read Access" ON documents
  FOR SELECT TO anon, authenticated USING (true);

-- Write: Service Role Only (n8n Ingestion)
CREATE POLICY "Service Role Full Access" ON documents
  FOR ALL TO service_role USING (true) WITH CHECK (true);


-- CHUNKS
-- Read: Public (RPCs use internal context, but direct select might be needed for debug)
CREATE POLICY "Public Read Access" ON chunks
  FOR SELECT TO anon, authenticated USING (true);

-- Write: Service Role Only (n8n Ingestion)
CREATE POLICY "Service Role Full Access" ON chunks
  FOR ALL TO service_role USING (true) WITH CHECK (true);


-- QUALITY CHECKS
-- Read: Public (Demo UI to show quality status)
CREATE POLICY "Public Read Access" ON quality_checks
  FOR SELECT TO anon, authenticated USING (true);

-- Write: Service Role Only (n8n Quality Pipeline)
CREATE POLICY "Service Role Full Access" ON quality_checks
  FOR ALL TO service_role USING (true) WITH CHECK (true);


-- QUERY AUDIT LOGS
-- Read: Public/Auth (User can see their own logs - simplified to Public for Demo)
CREATE POLICY "Public Read Access" ON query_audit_logs
  FOR SELECT TO anon, authenticated USING (true);

-- Write: Service Role (n8n Orchestrator logs the Q&A)
-- NOTE: If the UI logs directly, we would need to add an INSERT policy for anon.
-- Assuming n8n handles the Q&A logic and insertion.
CREATE POLICY "Service Role Full Access" ON query_audit_logs
  FOR ALL TO service_role USING (true) WITH CHECK (true);
