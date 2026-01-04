-- ============================================================
-- DEMO UD CONOCIMIENTO - SEED DATA
-- ============================================================
-- Initial data for the EUDI Wallet & eIDAS knowledge unit.
-- Includes the main UD, sample sources, and demo documents.
-- ============================================================

-- ============================================================
-- 1. DOCUMENTATION UNIT (EUDI/eIDAS)
-- ============================================================
INSERT INTO documentation_units (id, name, ud_type, domain, owner, status, description)
VALUES (
  'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d',
  'EUDI Wallet & eIDAS',
  'knowledge',
  'Regulatorio digital / Identidad Europea',
  'Equipo Legal Digital',
  'active',
  'Unidad documental de conocimiento sobre el marco regulatorio EUDI Wallet, eIDAS y eIDAS2. Incluye normativa europea, especificaciones técnicas ARF, y guías de implementación.'
);

-- ============================================================
-- 2. SOURCES (Feed Configuration)
-- ============================================================

-- EUR-Lex (Official EU Legislation)
INSERT INTO ud_sources (id, ud_id, name, source_type, url, schedule, status, config)
VALUES (
  'f1e2d3c4-b5a6-4987-8765-4321fedcba09',
  'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d',
  'EUR-Lex eIDAS Regulations',
  'web',
  'https://eur-lex.europa.eu/legal-content/EN/TXT/?uri=CELEX%3A32024R1183',
  '0 0 * * 0',
  'active',
  '{"keywords": ["eIDAS", "EUDI Wallet", "2024/1183"], "language": "EN"}'
);

-- EC Digital Identity Portal
INSERT INTO ud_sources (id, ud_id, name, source_type, url, schedule, status, config)
VALUES (
  'e2d3c4b5-a6f7-4876-9654-3210fedcba08',
  'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d',
  'EC Digital Identity Portal',
  'web',
  'https://ec.europa.eu/digital-building-blocks/sites/display/EUDIGITALIDENTITYWALLET',
  '0 0 * * 1',
  'active',
  '{"section": "EUDI Wallet Reference", "includeSubpages": true}'
);

-- GitHub ARF Repository
INSERT INTO ud_sources (id, ud_id, name, source_type, url, schedule, status, config)
VALUES (
  'd3c4b5a6-f7e8-4765-8543-2109fedcba07',
  'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d',
  'GitHub ARF Repository',
  'github',
  'https://github.com/eu-digital-identity-wallet/eudi-doc-architecture-and-reference-framework',
  '0 */6 * * *',
  'active',
  '{"branch": "main", "paths": ["arf.md", "docs/"], "watchReleases": true}'
);

-- Manual Entry (Internal docs)
INSERT INTO ud_sources (id, ud_id, name, source_type, url, schedule, status, config)
VALUES (
  'c4b5a6f7-e8d9-4654-7432-1098fedcba06',
  'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d',
  'Documentación Interna',
  'manual',
  NULL,
  'manual',
  'active',
  '{"allowedFormats": ["pdf", "md", "docx"], "requireApproval": true}'
);

-- ============================================================
-- 3. SAMPLE DOCUMENTS (Demo Corpus)
-- ============================================================

-- Version group IDs for document versioning
-- VG1: eIDAS2 Regulation
-- VG2: ARF Specification

-- Document 1: eIDAS2 Regulation (Main)
INSERT INTO documents (
  id, ud_id, source_id, title, category, subcategory, 
  version, version_group_id, status, 
  quality_score, quality_status, published_at
)
VALUES (
  '11111111-1111-4111-8111-111111111111',
  'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d',
  'f1e2d3c4-b5a6-4987-8765-4321fedcba09',
  'Regulation (EU) 2024/1183 - eIDAS2',
  'regulatory',
  'eIDAS2',
  '1.0',
  'aaaaaaaa-bbbb-4ccc-8ddd-eeeeeeeeeeee',
  'active',
  0.95,
  'ok',
  '2024-04-11'
);

-- Document 2: ARF 1.4
INSERT INTO documents (
  id, ud_id, source_id, title, category, subcategory,
  version, version_group_id, status,
  quality_score, quality_status, published_at
)
VALUES (
  '22222222-2222-4222-8222-222222222222',
  'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d',
  'd3c4b5a6-f7e8-4765-8543-2109fedcba07',
  'Architecture and Reference Framework (ARF)',
  'technical',
  'ARF',
  '1.4.0',
  'bbbbbbbb-cccc-4ddd-8eee-ffffffffffff',
  'superseded',
  0.88,
  'ok',
  '2024-02-01'
);

-- Document 3: ARF 1.5 (Current)
INSERT INTO documents (
  id, ud_id, source_id, title, category, subcategory,
  version, version_group_id, status,
  quality_score, quality_status, published_at
)
VALUES (
  '33333333-3333-4333-8333-333333333333',
  'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d',
  'd3c4b5a6-f7e8-4765-8543-2109fedcba07',
  'Architecture and Reference Framework (ARF)',
  'technical',
  'ARF',
  '1.5.0',
  'bbbbbbbb-cccc-4ddd-8eee-ffffffffffff',
  'active',
  0.92,
  'ok',
  '2024-06-15'
);

-- Update superseded_by for ARF 1.4
UPDATE documents 
SET superseded_by = '33333333-3333-4333-8333-333333333333'
WHERE id = '22222222-2222-4222-8222-222222222222';

-- Document 4: WSCD Certification Regulation
INSERT INTO documents (
  id, ud_id, source_id, title, category, subcategory,
  version, version_group_id, status,
  quality_score, quality_status, published_at
)
VALUES (
  '44444444-4444-4444-8444-444444444444',
  'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d',
  'f1e2d3c4-b5a6-4987-8765-4321fedcba09',
  'Regulation (EU) 2024/2981 - WSCD Certification',
  'security',
  'WSCD',
  '1.0',
  'cccccccc-dddd-4eee-8fff-000000000000',
  'active',
  0.90,
  'ok',
  '2024-12-04'
);

-- Document 5: Relying Party Registry
INSERT INTO documents (
  id, ud_id, source_id, title, category, subcategory,
  version, version_group_id, status,
  quality_score, quality_status, published_at
)
VALUES (
  '55555555-5555-4555-8555-555555555555',
  'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d',
  'f1e2d3c4-b5a6-4987-8765-4321fedcba09',
  'Regulation (EU) 2025/848 - Relying Party Registry',
  'regulatory',
  'eIDAS2',
  '1.0',
  'dddddddd-eeee-4fff-8000-111111111111',
  'active',
  0.85,
  'warning',
  '2025-01-15'
);

-- Document 6: Security Breach Notification
INSERT INTO documents (
  id, ud_id, source_id, title, category, subcategory,
  version, version_group_id, status,
  quality_score, quality_status, published_at
)
VALUES (
  '66666666-6666-4666-8666-666666666666',
  'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d',
  'f1e2d3c4-b5a6-4987-8765-4321fedcba09',
  'Regulation (EU) 2025/847 - Security Breach Notification',
  'security',
  'eIDAS2',
  '1.0',
  'eeeeeeee-ffff-4000-8111-222222222222',
  'active',
  0.93,
  'ok',
  '2025-01-15'
);

-- ============================================================
-- 4. QUALITY CHECKS (Sample Entries)
-- ============================================================

-- Quality checks for Document 5 (Relying Party Registry - has warning)
INSERT INTO quality_checks (document_id, check_type, severity, status, message, score)
VALUES 
  ('55555555-5555-4555-8555-555555555555', 'text_density', 'info', 'passed', 'Adequate text content density', 0.85),
  ('55555555-5555-4555-8555-555555555555', 'language_detection', 'info', 'passed', 'Primary language: English', 0.98),
  ('55555555-5555-4555-8555-555555555555', 'ocr_quality', 'warning', 'failed', 'Low confidence in some sections. Manual review recommended.', 0.72);

-- Quality checks for Document 1 (eIDAS2 - all passed)
INSERT INTO quality_checks (document_id, check_type, severity, status, message, score)
VALUES 
  ('11111111-1111-4111-8111-111111111111', 'text_density', 'info', 'passed', 'High quality text extraction', 0.95),
  ('11111111-1111-4111-8111-111111111111', 'structure_analysis', 'info', 'passed', 'Clear document structure with articles and recitals', 0.92),
  ('11111111-1111-4111-8111-111111111111', 'citation_validation', 'info', 'passed', 'All cross-references validated', 0.98);

-- ============================================================
-- 5. SAMPLE QUERY AUDIT LOG
-- ============================================================

INSERT INTO query_audit_logs (
  ud_id, question, context, response_summary, 
  cited_documents, chunks_used, model_used, embedding_model, latency_ms
)
VALUES (
  'a1b2c3d4-e5f6-4a5b-8c9d-0e1f2a3b4c5d',
  '¿Qué roles y obligaciones establece el marco EUDI Wallet para emisores y verificadores conforme a eIDAS2?',
  'Trabajo interno / Compliance',
  'El Reglamento eIDAS2 establece obligaciones diferenciadas para emisores (PID Providers) y verificadores (Relying Parties). Los emisores deben cumplir requisitos de seguridad WSCD según Regulation 2024/2981, mientras que los verificadores están sujetos al registro obligatorio conforme a Regulation 2025/848.',
  '[{"doc_id": "11111111-1111-4111-8111-111111111111", "title": "Regulation (EU) 2024/1183 - eIDAS2", "version": "1.0", "section": "Article 5a"}, {"doc_id": "44444444-4444-4444-8444-444444444444", "title": "Regulation (EU) 2024/2981 - WSCD Certification", "version": "1.0", "section": "Article 3"}]',
  12,
  'gpt-4.1',
  'text-embedding-3-large',
  2340
);
