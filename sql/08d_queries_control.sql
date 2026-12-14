-- Версия 1.0, этап 4
SET search_path TO grants;

\echo Q15: assignments outside expert competence, expected 0 rows.
-- Q15. Назначения вне компетенции эксперта.
-- Назначение: контроль данных, поиск назначений, где у эксперта нет компетенции по направлению заявки.
-- Источники: grants.assignment, grants.expert, grants.grant_application, grants.direction, grants.expert_direction.
-- Параметр: не задан, проверяются все назначения, в том числе отменённые.
-- Ожидаемое число строк: 0, пустой результат ожидаем.
SELECT e.email,
       ga.reg_number,
       d.name AS direction_name
FROM grants.assignment a
JOIN grants.expert e ON e.expert_id = a.expert_id
JOIN grants.grant_application ga ON ga.application_id = a.application_id
JOIN grants.direction d ON d.direction_id = ga.direction_id
WHERE NOT EXISTS (
        SELECT 1
        FROM grants.expert_direction ed
        WHERE ed.expert_id = a.expert_id
          AND ed.direction_id = ga.direction_id
     )
ORDER BY ga.reg_number, e.email;

\echo Q16: applications with a single completed expertise, expected 2 rows.
-- Q16. Заявки с единственной завершённой экспертизой.
-- Назначение: контроль данных, поиск заявок, которые оценены только одним экспертом.
-- Источники: grants.v_completed_expertise, grants.grant_application.
-- Параметр: не задан; отбор по числу завершённых экспертиз в HAVING.
-- Ожидаемое число строк: 2.
SELECT ga.reg_number,
       ga.title
FROM grants.v_completed_expertise vc
JOIN grants.grant_application ga ON ga.application_id = vc.application_id
WHERE TRUE
GROUP BY ga.application_id, ga.reg_number, ga.title
HAVING COUNT(DISTINCT vc.assignment_id) = 1
ORDER BY ga.reg_number;

\echo Q17: data of cancelled assignments, expected 4 rows.
-- Q17. Данные отменённых назначений.
-- Назначение: контроль данных, проверка сохранённых оценок и заключений у отменённых назначений.
-- Источники: grants.assignment, grants.expert, grants.grant_application, grants.score, grants.conclusion.
-- Параметр: не задан, выводятся все отменённые назначения.
-- Ожидаемое число строк: 4.
SELECT e.email,
       ga.reg_number,
       a.cancelled_at,
       COUNT(s.comp_criterion_id) AS scores_count,
       CASE WHEN COUNT(c.assignment_id) > 0 THEN 'да' ELSE 'нет' END AS has_conclusion
FROM grants.assignment a
JOIN grants.expert e ON e.expert_id = a.expert_id
JOIN grants.grant_application ga ON ga.application_id = a.application_id
LEFT JOIN grants.score s ON s.assignment_id = a.assignment_id
LEFT JOIN grants.conclusion c ON c.assignment_id = a.assignment_id
WHERE a.cancelled_at IS NOT NULL
GROUP BY a.assignment_id, e.email, ga.reg_number, a.cancelled_at
ORDER BY e.email, ga.reg_number;
-- КОНЕЦ ФАЙЛА: 08d_queries_control.sql