-- Версия 1.0, этап 4
SET search_path TO grants;

\echo Q06: assignment history of the application, expected 3 rows.
-- Q06. История назначений заявки.
-- Назначение: ход экспертизы, просмотр всех назначений заявки, включая отменённые, и их состояния.
-- Источники: grants.assignment, grants.expert, grants.grant_application, grants.conclusion.
-- Параметр: регистрационный номер заявки 'VS-26-006', записан литералом в WHERE.
-- Состояние назначения: 'отменено', иначе 'завершено' при наличии заключения, иначе 'не завершено'.
-- Ожидаемое число строк: 3.
SELECT e.email,
       a.type,
       a.assigned_at,
       a.cancelled_at,
       CASE
           WHEN a.cancelled_at IS NOT NULL THEN 'отменено'
           WHEN c.assignment_id IS NOT NULL THEN 'завершено'
           ELSE 'не завершено'
       END AS state
FROM grants.assignment a
JOIN grants.expert e ON e.expert_id = a.expert_id
JOIN grants.grant_application ga ON ga.application_id = a.application_id
LEFT JOIN grants.conclusion c ON c.assignment_id = a.assignment_id
WHERE ga.reg_number = 'VS-26-006'
ORDER BY a.assigned_at, e.email;

\echo Q07: expertise progress of competition applications, expected 8 rows.
-- Q07. Состояние экспертизы по заявкам конкурса.
-- Назначение: ход экспертизы, сводка по заявкам конкурса, включая заявки без назначений.
-- Источники: grants.grant_application, grants.competition, grants.assignment, grants.v_active_assignment, grants.v_completed_expertise.
-- Параметр: название конкурса 'Конкурс «Весна 2026»', записан литералом в WHERE.
-- Ожидаемое число строк: 8.
SELECT ga.reg_number,
       COUNT(DISTINCT va.assignment_id) AS active_assignments,
       COUNT(DISTINCT vc.assignment_id) AS completed_expertises,
       COUNT(DISTINCT a.assignment_id) FILTER (WHERE a.cancelled_at IS NOT NULL) AS cancelled_assignments
FROM grants.grant_application ga
JOIN grants.competition c ON c.competition_id = ga.competition_id
LEFT JOIN grants.assignment a ON a.application_id = ga.application_id
LEFT JOIN grants.v_active_assignment va ON va.application_id = ga.application_id
LEFT JOIN grants.v_completed_expertise vc ON vc.application_id = ga.application_id
WHERE c.name = 'Конкурс «Весна 2026»'
GROUP BY ga.application_id, ga.reg_number
ORDER BY ga.reg_number;

\echo Q08: unfinished expertises, expected 5 rows.
-- Q08. Незавершённые экспертизы.
-- Назначение: ход экспертизы, поиск действующих назначений без заключения и оценка полноты выставленных оценок.
-- Источники: grants.v_active_assignment, grants.v_completed_expertise, grants.expert, grants.grant_application, grants.score, grants.competition_criterion.
-- Параметр: не задан, выводятся все действующие назначения без заключения.
-- Ожидаемое число строк: 5.
SELECT ga.reg_number,
       e.email,
       COUNT(DISTINCT s.comp_criterion_id) AS scored_criteria,
       COUNT(DISTINCT cc.comp_criterion_id) AS required_criteria
FROM grants.v_active_assignment va
JOIN grants.expert e ON e.expert_id = va.expert_id
JOIN grants.grant_application ga ON ga.application_id = va.application_id
LEFT JOIN grants.score s ON s.assignment_id = va.assignment_id
LEFT JOIN grants.competition_criterion cc ON cc.competition_id = ga.competition_id
WHERE NOT EXISTS (
        SELECT 1
        FROM grants.v_completed_expertise vc
        WHERE vc.assignment_id = va.assignment_id
     )
GROUP BY ga.reg_number, e.email
ORDER BY ga.reg_number, e.email;
-- КОНЕЦ ФАЙЛА: 08b_queries_progress.sql