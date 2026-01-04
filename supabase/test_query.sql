-- ============================================================
-- TEST: VECTOR SEARCH VERIFICATION
-- ============================================================
-- Since the seeded data does not contain actual 3072-dim embeddings
-- (chunks table is empty), we must first insert a dummy chunk
-- to verify the search function `match_chunks_ud`.
-- ============================================================

-- 1. Insert a dummy chunk for the 'eIDAS2' document
-- We generate a vector of 3072 dimensions filled with 0.1
INSERT INTO chunks (document_id, text, chunk_index, embedding)
SELECT
  id,
  'This is a TEST CHUNK to verify vector search capabilities on the new Supabase instance.',
  0,
  array_fill(0.1::real, ARRAY[3072])::vector
FROM documents
WHERE title = 'Regulation (EU) 2024/1183 - eIDAS2'
LIMIT 1;

-- 2. Execute the Search RPC
-- We search using the SAME vector, so we expect a similarity of 1.0 (or very close)
-- and the return of our dummy chunk.
SELECT * FROM match_chunks_ud(
  array_fill(0.1::real, ARRAY[3072])::vector, -- Query Embedding (Same as insert)
  (SELECT id FROM documentation_units WHERE name = 'EUDI Wallet & eIDAS'), -- UD ID
  5,   -- Limit
  NULL, -- Filter Category
  0.0  -- Min Similarity
);
