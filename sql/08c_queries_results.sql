-- Версия 1.0, этап 4
SET search_path TO grants;

\echo Q09: expert totals of completed expertises, expected 8 rows.
-- Q09. Баллы экспертов по завершённым экспертизам конкурса.
-- Назначение: результаты экспертизы, итоговый балл каждого эксперта по заявке конкурса.
-- Источники: grants.v_completed_expertise, grants.expert, grants.grant_application, grants.competition, grants.score, grants.competition_criterion.
-- Параметр: название конкурса 'Конкурс «Лето 2026»', записан литералом в WHERE.
-- Итог эксперта: ROUND(SUM(points * weight) / 10, 2).
-- Ожидаемое число строк: 8.
SELECT ga.reg_number,
       e.email,
       vc.type,
       ROUND(SUM(s.points * cc.weight) / 10, 2) AS total_score
FROM grants.v_completed_expertise vc
JOIN grants.expert e ON e.expert_id = vc.expert_id
JOIN grants.grant_application ga ON ga.application_id = vc.application_id
JOIN grants.competition c ON c.competition_id = ga.competition_id
JOIN grants.score s ON s.assignment_id = vc.assignment_id
JOIN grants.competition_criterion cc ON cc.comp_criterion_id = s.comp_criterion_id
WHERE c.name = 'Конкурс «Лето 2026»'
GROUP BY ga.reg_number, e.email, vc.type
ORDER BY ga.reg_number, e.email;

\echo Q10: application score by criteria, expected 4 rows.
-- Q10. Расчёт балла заявки по критериям.
-- Назначение: результаты экспертизы, разбор балла заявки по каждому критерию конкурса.
-- Источники: grants.v_completed_expertise, grants.grant_application, grants.score, grants.competition_criterion, grants.criterion.
-- Параметр: регистрационный номер заявки 'VS-26-003', записан литералом в WHERE.
-- Среднее перед умножением на вес не округляется; avg_points округляется только для вывода.
-- Ожидаемое число строк: 4.
SELECT cr.name AS criterion_name,
       COUNT(DISTINCT vc.assignment_id) AS experts_count,
       ROUND(AVG(s.points), 2) AS avg_points,
       cc.weight,
       ROUND(AVG(s.points) * cc.weight / 10, 2) AS criterion_score
FROM grants.v_completed_expertise vc
JOIN grants.grant_application ga ON ga.application_id = vc.application_id
JOIN grants.score s ON s.assignment_id = vc.assignment_id
JOIN grants.competition_criterion cc ON cc.comp_criterion_id = s.comp_criterion_id
JOIN grants.criterion cr ON cr.criterion_id = cc.criterion_id
WHERE ga.reg_number = 'VS-26-003'
GROUP BY cc.comp_criterion_id, cr.name, cc.weight
ORDER BY cr.name;

\echo Q11: application rating by competitions, expected 11 rows.
-- Q11. Рейтинг заявок по конкурсам.
-- Назначение: результаты экспертизы, сравнение заявок внутри конкурса по рейтингу.
-- Источники: grants.v_completed_expertise, grants.score, grants.competition_criterion, grants.grant_application, grants.competition.
-- Параметр: не задан, выводятся все конкурсы, но только заявки с хотя бы одной завершённой экспертизой.
-- Расчёт: среднее по критерию без округления, вклад ROUND(AVG(points) * weight / 10, 2), рейтинг как сумма вкладов,
-- место RANK() внутри конкурса по убыванию рейтинга.
-- Ожидаемое число строк: 11.
WITH criterion_avg AS (
    SELECT vc.application_id,
           s.comp_criterion_id,
           AVG(s.points) AS avg_points
    FROM grants.v_completed_expertise vc
    JOIN grants.score s ON s.assignment_id = vc.assignment_id
    GROUP BY vc.application_id, s.comp_criterion_id
),
criterion_score AS (
    SELECT ca.application_id,
           ROUND(ca.avg_points * cc.weight / 10, 2) AS criterion_score
    FROM criterion_avg ca
    JOIN grants.competition_criterion cc ON cc.comp_criterion_id = ca.comp_criterion_id
),
application_rating AS (
    SELECT cs.application_id,
           SUM(cs.criterion_score) AS rating
    FROM criterion_score cs
    GROUP BY cs.application_id
),
completed_count AS (
    SELECT vc.application_id,
           COUNT(DISTINCT vc.assignment_id) AS completed_expertises
    FROM grants.v_completed_expertise vc
    GROUP BY vc.application_id
)
SELECT c.name AS competition_name,
       RANK() OVER (PARTITION BY c.competition_id ORDER BY ar.rating DESC) AS rank_position,
       ga.reg_number,
       ga.title,
       ar.rating,
       ccnt.completed_expertises
FROM application_rating ar
JOIN grants.grant_application ga ON ga.application_id = ar.application_id
JOIN grants.competition c ON c.competition_id = ga.competition_id
JOIN completed_count ccnt ON ccnt.application_id = ar.application_id
WHERE ccnt.completed_expertises > 0
ORDER BY c.period_start, rank_position, ga.reg_number;

\echo Q12: score differences of the application, expected 4 rows.
-- Q12. Расхождения оценок по заявке.
-- Назначение: результаты экспертизы, анализ разброса баллов экспертов по критериям заявки.
-- Источники: grants.v_completed_expertise, grants.grant_application, grants.score, grants.competition_criterion, grants.criterion.
-- Параметр: регистрационный номер заявки 'VS-26-003', записан литералом в WHERE.
-- Расхождение считается только для критериев, которые оценили не менее двух экспертов; нулевое расхождение включается.
-- Ожидаемое число строк: 4.
WITH criterion_stats AS (
    SELECT cc.comp_criterion_id,
           cr.name AS criterion_name,
           COUNT(DISTINCT vc.assignment_id) AS experts_count,
           MIN(s.points) AS min_points,
           MAX(s.points) AS max_points
    FROM grants.v_completed_expertise vc
    JOIN grants.grant_application ga ON ga.application_id = vc.application_id
    JOIN grants.score s ON s.assignment_id = vc.assignment_id
    JOIN grants.competition_criterion cc ON cc.comp_criterion_id = s.comp_criterion_id
    JOIN grants.criterion cr ON cr.criterion_id = cc.criterion_id
    WHERE ga.reg_number = 'VS-26-003'
    GROUP BY cc.comp_criterion_id, cr.name
)
SELECT cs.criterion_name,
       cs.experts_count,
       cs.min_points,
       cs.max_points,
       cs.max_points - cs.min_points AS gap
FROM criterion_stats cs
WHERE cs.experts_count >= 2
ORDER BY gap DESC, cs.criterion_name;

\echo Q13: summary of score differences, expected 9 rows.
-- Q13. Сводка расхождений по заявкам.
-- Назначение: результаты экспертизы, сводка разброса оценок по заявкам с несколькими завершёнными экспертизами.
-- Источники: grants.v_completed_expertise, grants.score, grants.grant_application.
-- Параметр: не задан; отбираются заявки, у которых не менее двух завершённых экспертиз (HAVING).
-- Расхождение по критерию считается только при двух и более оценивших экспертах.
-- Ожидаемое число строк: 9.
WITH completed_scores AS (
    SELECT vc.application_id,
           vc.assignment_id,
           s.comp_criterion_id,
           s.points
    FROM grants.v_completed_expertise vc
    JOIN grants.score s ON s.assignment_id = vc.assignment_id
),
criterion_gaps AS (
    SELECT cs.application_id,
           cs.comp_criterion_id,
           MAX(cs.points) - MIN(cs.points) AS gap
    FROM completed_scores cs
    GROUP BY cs.application_id, cs.comp_criterion_id
    HAVING COUNT(DISTINCT cs.assignment_id) >= 2
)
SELECT ga.reg_number,
       COUNT(DISTINCT cs.assignment_id) AS experts_count,
       COUNT(DISTINCT cg.comp_criterion_id) FILTER (WHERE cg.gap > 0) AS criteria_with_difference,
       MAX(cg.gap) AS max_gap
FROM completed_scores cs
JOIN grants.grant_application ga ON ga.application_id = cs.application_id
LEFT JOIN criterion_gaps cg ON cg.application_id = cs.application_id
                           AND cg.comp_criterion_id = cs.comp_criterion_id
WHERE TRUE
GROUP BY ga.application_id, ga.reg_number
HAVING COUNT(DISTINCT cs.assignment_id) >= 2
ORDER BY max_gap DESC, ga.reg_number;

\echo Q14: expert recommendations by applications, expected 11 rows.
-- Q14. Рекомендации экспертов по заявкам.
-- Назначение: результаты экспертизы, подсчёт мнений экспертов по каждой заявке; решением о гранте не является.
-- Источники: grants.v_completed_expertise, grants.grant_application.
-- Параметр: не задан, учитываются только завершённые экспертизы.
-- Ожидаемое число строк: 11.
SELECT ga.reg_number,
       COUNT(*) FILTER (WHERE vc.recommendation = 'рекомендовать') AS recommend,
       COUNT(*) FILTER (WHERE vc.recommendation = 'рекомендовать с доработкой') AS recommend_with_revision,
       COUNT(*) FILTER (WHERE vc.recommendation = 'не рекомендовать') AS not_recommend
FROM grants.v_completed_expertise vc
JOIN grants.grant_application ga ON ga.application_id = vc.application_id
WHERE TRUE
GROUP BY ga.application_id, ga.reg_number
ORDER BY ga.reg_number;
-- КОНЕЦ ФАЙЛА: 08c_queries_results.sql