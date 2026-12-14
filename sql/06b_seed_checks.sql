-- Версия 1.0, этап 3
SET search_path TO grants;

\echo A: row counts by table, expected 13 rows plus total 225.
WITH counts AS (
    SELECT 'direction' AS item, (SELECT COUNT(*) FROM grants.direction) AS actual, 5 AS expected
    UNION ALL SELECT 'competition', (SELECT COUNT(*) FROM grants.competition), 3
    UNION ALL SELECT 'criterion', (SELECT COUNT(*) FROM grants.criterion), 6
    UNION ALL SELECT 'grant_application', (SELECT COUNT(*) FROM grants.grant_application), 16
    UNION ALL SELECT 'expert', (SELECT COUNT(*) FROM grants.expert), 10
    UNION ALL SELECT 'conflict_basis_type', (SELECT COUNT(*) FROM grants.conflict_basis_type), 6
    UNION ALL SELECT 'competition_criterion', (SELECT COUNT(*) FROM grants.competition_criterion), 11
    UNION ALL SELECT 'expert_direction', (SELECT COUNT(*) FROM grants.expert_direction), 16
    UNION ALL SELECT 'conflict_of_interest', (SELECT COUNT(*) FROM grants.conflict_of_interest), 6
    UNION ALL SELECT 'conflict_basis', (SELECT COUNT(*) FROM grants.conflict_basis), 7
    UNION ALL SELECT 'assignment', (SELECT COUNT(*) FROM grants.assignment), 30
    UNION ALL SELECT 'score', (SELECT COUNT(*) FROM grants.score), 87
    UNION ALL SELECT 'conclusion', (SELECT COUNT(*) FROM grants.conclusion), 22
)
SELECT item, actual, expected, CASE WHEN actual = expected THEN 'OK' ELSE 'FAIL' END AS ok
FROM counts
UNION ALL
SELECT 'total', SUM(actual), 225, CASE WHEN SUM(actual) = 225 THEN 'OK' ELSE 'FAIL' END
FROM counts
ORDER BY item;

\echo B: derived counts, all ok must be OK.
WITH derived AS (
    SELECT 'assignments_cancelled' AS item,
           (SELECT COUNT(*) FROM grants.assignment WHERE cancelled_at IS NOT NULL) AS actual,
           4 AS expected
    UNION ALL SELECT 'v_active_assignment', (SELECT COUNT(*) FROM grants.v_active_assignment), 26
    UNION ALL SELECT 'v_completed_expertise', (SELECT COUNT(*) FROM grants.v_completed_expertise), 21
    UNION ALL SELECT 'assignments_additional', (SELECT COUNT(*) FROM grants.assignment WHERE type = 'дополнительная'), 2
    UNION ALL SELECT 'conflicts_declaration', (SELECT COUNT(*) FROM grants.conflict_of_interest WHERE result = 'допущено с декларацией'), 1
    UNION ALL SELECT 'conflicts_rejection', (SELECT COUNT(*) FROM grants.conflict_of_interest WHERE result = 'отвод'), 3
    UNION ALL SELECT 'conflicts_pending', (SELECT COUNT(*) FROM grants.conflict_of_interest WHERE result = 'ожидает рассмотрения'), 2
    UNION ALL SELECT 'applications_without_assignment',
           (SELECT COUNT(*) FROM grants.grant_application a
            WHERE NOT EXISTS (SELECT 1 FROM grants.assignment asg WHERE asg.application_id = a.application_id)), 2
    UNION ALL SELECT 'competitions_weight_not_100',
           (SELECT COUNT(*) FROM (
                SELECT comp.competition_id
                FROM grants.competition comp
                LEFT JOIN grants.competition_criterion cc ON cc.competition_id = comp.competition_id
                GROUP BY comp.competition_id
                HAVING COALESCE(SUM(cc.weight), 0) <> 100
            ) t), 0
    UNION ALL SELECT 'active_without_conclusion',
           (SELECT COUNT(*) FROM grants.v_active_assignment v
            WHERE NOT EXISTS (SELECT 1 FROM grants.conclusion c WHERE c.assignment_id = v.assignment_id)), 5
)
SELECT item, actual, expected, CASE WHEN actual = expected THEN 'OK' ELSE 'FAIL' END AS ok
FROM derived
ORDER BY item;

\echo V1: cancelled assignments, expected 4 rows.
SELECT e.email, a.reg_number, asg.cancelled_at
FROM grants.assignment asg
JOIN grants.expert e ON e.expert_id = asg.expert_id
JOIN grants.grant_application a ON a.application_id = asg.application_id
WHERE asg.cancelled_at IS NOT NULL
ORDER BY e.email, a.reg_number;

\echo V2: applications without assignments, expected 2 rows.
SELECT a.reg_number
FROM grants.grant_application a
WHERE NOT EXISTS (SELECT 1 FROM grants.assignment asg WHERE asg.application_id = a.application_id)
ORDER BY a.reg_number;

\echo V3: active assignments without conclusion, expected 5 rows.
SELECT e.email, a.reg_number
FROM grants.v_active_assignment v
JOIN grants.expert e ON e.expert_id = v.expert_id
JOIN grants.grant_application a ON a.application_id = v.application_id
WHERE NOT EXISTS (SELECT 1 FROM grants.conclusion c WHERE c.assignment_id = v.assignment_id)
ORDER BY e.email, a.reg_number;
-- КОНЕЦ ФАЙЛА: 06b_seed_checks.sql