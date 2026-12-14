-- Версия 1.0, этап 2
SET search_path TO grants;

\echo A: object counts, columns item actual expected ok, all ok must be OK.
WITH counts AS (
    SELECT 'tables' AS item,
           (SELECT COUNT(*)
            FROM information_schema.tables
            WHERE table_schema = 'grants' AND table_type = 'BASE TABLE') AS actual,
           13 AS expected
    UNION ALL
    SELECT 'constraints_p',
           (SELECT COUNT(*)
            FROM pg_constraint con
            JOIN pg_namespace n ON n.oid = con.connamespace
            WHERE n.nspname = 'grants' AND con.contype = 'p'),
           13
    UNION ALL
    SELECT 'constraints_f',
           (SELECT COUNT(*)
            FROM pg_constraint con
            JOIN pg_namespace n ON n.oid = con.connamespace
            WHERE n.nspname = 'grants' AND con.contype = 'f'),
           15
    UNION ALL
    SELECT 'constraints_u',
           (SELECT COUNT(*)
            FROM pg_constraint con
            JOIN pg_namespace n ON n.oid = con.connamespace
            WHERE n.nspname = 'grants' AND con.contype = 'u'),
           9
    UNION ALL
    SELECT 'constraints_c',
           (SELECT COUNT(*)
            FROM pg_constraint con
            JOIN pg_namespace n ON n.oid = con.connamespace
            WHERE n.nspname = 'grants' AND con.contype = 'c'),
           9
    UNION ALL
    SELECT 'indexes_idx',
           (SELECT COUNT(*)
            FROM pg_indexes
            WHERE schemaname = 'grants' AND indexname LIKE 'idx_%'),
           8
    UNION ALL
    SELECT 'functions',
           (SELECT COUNT(*)
            FROM pg_proc p
            JOIN pg_namespace n ON n.oid = p.pronamespace
            WHERE n.nspname = 'grants'),
           7
    UNION ALL
    SELECT 'triggers_user',
           (SELECT COUNT(*)
            FROM pg_trigger t
            JOIN pg_class cl ON cl.oid = t.tgrelid
            JOIN pg_namespace n ON n.oid = cl.relnamespace
            WHERE n.nspname = 'grants' AND t.tgisinternal = false),
           7
    UNION ALL
    SELECT 'views',
           (SELECT COUNT(*)
            FROM information_schema.views
            WHERE table_schema = 'grants'),
           2
)
SELECT item,
       actual,
       expected,
       CASE WHEN actual = expected THEN 'OK' ELSE 'FAIL' END AS ok
FROM counts
ORDER BY item;

\echo K1: conflicts without basis, expected 0 rows.
SELECT c.conflict_id,
       c.expert_id,
       c.application_id,
       c.result
FROM grants.conflict_of_interest c
WHERE NOT EXISTS (
    SELECT 1
    FROM grants.conflict_basis cb
    WHERE cb.conflict_id = c.conflict_id
)
ORDER BY c.conflict_id;

\echo K2a: active assignments with rejection conflict, expected 0 rows.
SELECT a.assignment_id,
       a.expert_id,
       a.application_id
FROM grants.assignment a
WHERE a.cancelled_at IS NULL
  AND EXISTS (
      SELECT 1
      FROM grants.conflict_of_interest c
      WHERE c.expert_id = a.expert_id
        AND c.application_id = a.application_id
        AND c.result = 'отвод'
  )
ORDER BY a.assignment_id;

\echo K2b: active assignments with pending conflict, reference only, not an error.
SELECT a.assignment_id,
       a.expert_id,
       a.application_id,
       c.detected_at
FROM grants.assignment a
JOIN grants.conflict_of_interest c
  ON c.expert_id = a.expert_id
 AND c.application_id = a.application_id
WHERE a.cancelled_at IS NULL
  AND c.result = 'ожидает рассмотрения'
ORDER BY a.assignment_id;

\echo K3: competitions with weight sum not 100, expected 0 rows.
SELECT comp.competition_id,
       comp.name,
       COALESCE(SUM(cc.weight), 0) AS weight_sum
FROM grants.competition comp
LEFT JOIN grants.competition_criterion cc ON cc.competition_id = comp.competition_id
GROUP BY comp.competition_id, comp.name
HAVING COALESCE(SUM(cc.weight), 0) <> 100
ORDER BY comp.competition_id;

\echo K4: conclusions with incomplete scores, expected 0 rows.
SELECT con.assignment_id,
       COUNT(*) AS missing_criteria_count
FROM grants.conclusion con
JOIN grants.assignment a ON a.assignment_id = con.assignment_id
JOIN grants.grant_application ga ON ga.application_id = a.application_id
JOIN grants.competition_criterion cc ON cc.competition_id = ga.competition_id
WHERE NOT EXISTS (
    SELECT 1
    FROM grants.score s
    WHERE s.assignment_id = con.assignment_id
      AND s.comp_criterion_id = cc.comp_criterion_id
)
GROUP BY con.assignment_id
ORDER BY con.assignment_id;
-- КОНЕЦ ФАЙЛА: 06_checks.sql