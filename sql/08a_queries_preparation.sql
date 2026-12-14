-- Версия 1.0, этап 4
SET search_path TO grants;

\echo Q01: applications of the competition, expected 8 rows.
-- Q01. Заявки конкурса.
-- Назначение: подготовка конкурса, просмотр состава заявок перед назначением экспертов.
-- Источники: grants.grant_application, grants.competition, grants.direction.
-- Параметр: название конкурса 'Конкурс «Весна 2026»', записан литералом в WHERE.
-- Ожидаемое число строк: 8.
SELECT ga.reg_number,
       ga.title,
       d.name AS direction_name,
       ga.applicant_org
FROM grants.grant_application ga
JOIN grants.competition c ON c.competition_id = ga.competition_id
JOIN grants.direction d ON d.direction_id = ga.direction_id
WHERE c.name = 'Конкурс «Весна 2026»'
ORDER BY ga.reg_number;

\echo Q02: criteria and weights of competitions, expected 3 rows.
-- Q02. Критерии и веса конкурсов.
-- Назначение: подготовка конкурса, проверка состава критериев и суммы весов до начала экспертизы.
-- Источники: grants.competition, grants.competition_criterion (LEFT JOIN, конкурс без критериев сохраняется).
-- Параметр: не задан, выводятся все конкурсы.
-- Для конкурса без критериев criteria_count и weight_sum равны 0, а не NULL.
-- Ожидаемое число строк: 3.
SELECT c.name AS competition_name,
       COUNT(cc.comp_criterion_id) AS criteria_count,
       COALESCE(SUM(cc.weight), 0) AS weight_sum
FROM grants.competition c
LEFT JOIN grants.competition_criterion cc ON cc.competition_id = c.competition_id
WHERE TRUE
GROUP BY c.competition_id, c.name, c.period_start
ORDER BY c.period_start;

\echo Q03: expert candidates for the application, expected 1 rows.
-- Q03. Подбор экспертов для заявки.
-- Назначение: назначение экспертов, подбор кандидатов по компетенции без блокирующего конфликта и без назначения на заявку.
-- Источники: grants.grant_application, grants.expert, grants.expert_direction, grants.conflict_of_interest, grants.assignment, grants.v_active_assignment.
-- Параметр: регистрационный номер заявки 'OS-26-003', записан литералом в WHERE.
-- Условие соединения с экспертом: наличие компетенции по направлению заявки (EXISTS).
-- Исключают только конфликты 'ожидает рассмотрения' и 'отвод'; 'допущено с декларацией' эксперта не исключает.
-- Ожидаемое число строк: 1.
SELECT e.email,
       e.last_name,
       e.first_name,
       e.organization,
       COUNT(DISTINCT va.assignment_id) AS active_assignments
FROM grants.grant_application ga
JOIN grants.expert e ON EXISTS (
        SELECT 1
        FROM grants.expert_direction ed
        WHERE ed.expert_id = e.expert_id
          AND ed.direction_id = ga.direction_id
     )
LEFT JOIN grants.v_active_assignment va ON va.expert_id = e.expert_id
WHERE ga.reg_number = 'OS-26-003'
  AND NOT EXISTS (
        SELECT 1
        FROM grants.conflict_of_interest c
        WHERE c.expert_id = e.expert_id
          AND c.application_id = ga.application_id
          AND c.result IN ('ожидает рассмотрения', 'отвод')
     )
  AND NOT EXISTS (
        SELECT 1
        FROM grants.assignment a
        WHERE a.expert_id = e.expert_id
          AND a.application_id = ga.application_id
     )
GROUP BY e.expert_id, e.email, e.last_name, e.first_name, e.organization
ORDER BY active_assignments, e.last_name;

\echo Q04: expert workload, expected 10 rows.
-- Q04. Загрузка экспертов.
-- Назначение: назначение экспертов, оценка текущей загрузки каждого эксперта.
-- Источники: grants.expert, grants.assignment, grants.v_active_assignment, grants.v_completed_expertise.
-- Параметр: не задан, выводятся все эксперты, в том числе без назначений.
-- Ожидаемое число строк: 10.
SELECT e.email,
       e.last_name,
       e.first_name,
       COUNT(DISTINCT va.assignment_id) AS active_assignments,
       COUNT(DISTINCT vc.assignment_id) AS completed_expertises,
       COUNT(DISTINCT a.assignment_id) FILTER (WHERE a.cancelled_at IS NOT NULL) AS cancelled_assignments
FROM grants.expert e
LEFT JOIN grants.assignment a ON a.expert_id = e.expert_id
LEFT JOIN grants.v_active_assignment va ON va.expert_id = e.expert_id
LEFT JOIN grants.v_completed_expertise vc ON vc.expert_id = e.expert_id
WHERE TRUE
GROUP BY e.expert_id, e.email, e.last_name, e.first_name
ORDER BY e.email;

\echo Q05: conflicts of interest with bases, expected 6 rows.
-- Q05. Конфликты интересов и их основания.
-- Назначение: контроль конфликта интересов, просмотр всех конфликтов с перечнем оснований.
-- Источники: grants.conflict_of_interest, grants.expert, grants.grant_application, grants.conflict_basis, grants.conflict_basis_type.
-- Параметр: не задан, выводятся все конфликты, у которых есть основания.
-- Основания перечисляются через '; ' в алфавитном порядке.
-- Ожидаемое число строк: 6.
SELECT ga.reg_number,
       e.email,
       c.result,
       c.detected_at,
       c.considered_at,
       STRING_AGG(bt.name, '; ' ORDER BY bt.name) AS basis_list
FROM grants.conflict_of_interest c
JOIN grants.expert e ON e.expert_id = c.expert_id
JOIN grants.grant_application ga ON ga.application_id = c.application_id
JOIN grants.conflict_basis cb ON cb.conflict_id = c.conflict_id
JOIN grants.conflict_basis_type bt ON bt.basis_type_id = cb.basis_type_id
WHERE TRUE
GROUP BY c.conflict_id, ga.reg_number, e.email, c.result, c.detected_at, c.considered_at
ORDER BY ga.reg_number, e.email;