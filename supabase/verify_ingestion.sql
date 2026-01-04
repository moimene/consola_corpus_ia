-- ============================================================
-- VERIFY INGESTION RESULTS
-- ============================================================

SELECT 
    d.title,
    d.version,
    d.created_at,
    d.status,
    COUNT(c.id) as total_chunks,
    -- Check if embeddings are actually populated (not null)
    COUNT(c.embedding) as embedded_chunks
FROM documents d
LEFT JOIN chunks c ON d.id = c.document_id
GROUP BY d.id, d.title, d.version, d.created_at, d.status
ORDER BY d.created_at DESC
LIMIT 5;
