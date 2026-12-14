-- Версия 1.0, этап 3
SET search_path TO grants;

BEGIN;

-- Шаг 1. Конфликты ПОСЛЕ назначений (3 строки).
-- Отвод после назначения: триггер сам отменит назначение датой рассмотрения.
-- Конфликт в рассмотрении назначение не отменяет.
INSERT INTO grants.conflict_of_interest (expert_id, application_id, result, detected_at, considered_at)
SELECT e.expert_id, a.application_id, v.result, v.detected_at, v.considered_at
FROM (VALUES
 ('lebedeva.i@example.invalid', 'VS-26-006', 'отвод', DATE '2026-03-18', DATE '2026-03-20'),
 ('egorova.a@example.invalid', 'LT-26-005', 'отвод', DATE '2026-07-10', DATE '2026-07-12'),
 ('lebedeva.i@example.invalid', 'OS-26-001', 'ожидает рассмотрения', DATE '2026-10-20', NULL::date)
) AS v(email, reg_number, result, detected_at, considered_at)
JOIN grants.expert e ON e.email = v.email
JOIN grants.grant_application a ON a.reg_number = v.reg_number;

-- Основания конфликтов сразу после их вставки (3 строки)
INSERT INTO grants.conflict_basis (conflict_id, basis_type_id)
SELECT c.conflict_id, bt.basis_type_id
FROM (VALUES
 ('lebedeva.i@example.invalid', 'VS-26-006', 'Работа в одной организации'),
 ('egorova.a@example.invalid', 'LT-26-005', 'Родственные связи'),
 ('lebedeva.i@example.invalid', 'OS-26-001', 'Работа в одной организации')
) AS v(email, reg_number, basis_name)
JOIN grants.expert e ON e.email = v.email
JOIN grants.grant_application a ON a.reg_number = v.reg_number
JOIN grants.conflict_of_interest c ON c.expert_id = e.expert_id AND c.application_id = a.application_id
JOIN grants.conflict_basis_type bt ON bt.name = v.basis_name;

-- Шаг 2. Замена эксперта по заявке VS-26-006: новое назначение вместо отменённого (1 строка)
INSERT INTO grants.assignment (expert_id, application_id, type, assigned_at)
SELECT e.expert_id, a.application_id, 'основная', DATE '2026-03-21'
FROM (VALUES ('zaitseva.e@example.invalid', 'VS-26-006')) AS v(email, reg_number)
JOIN grants.expert e ON e.email = v.email
JOIN grants.grant_application a ON a.reg_number = v.reg_number;

-- Оценки нового назначения (4 строки), баллы не требуют комментариев
INSERT INTO grants.score (assignment_id, comp_criterion_id, points, comment_text)
SELECT asg.assignment_id, cc.comp_criterion_id, v.points, NULL
FROM (VALUES
 ('zaitseva.e@example.invalid', 'VS-26-006', 'Актуальность и значимость', 7),
 ('zaitseva.e@example.invalid', 'VS-26-006', 'Новизна подхода', 6),
 ('zaitseva.e@example.invalid', 'VS-26-006', 'Обоснованность методики', 8),
 ('zaitseva.e@example.invalid', 'VS-26-006', 'Реализуемость и риски', 7)
) AS v(email, reg_number, criterion_name, points)
JOIN grants.expert e ON e.email = v.email
JOIN grants.grant_application a ON a.reg_number = v.reg_number
JOIN grants.assignment asg ON asg.expert_id = e.expert_id AND asg.application_id = a.application_id
JOIN grants.competition_criterion cc ON cc.competition_id = a.competition_id
JOIN grants.criterion cr ON cr.criterion_id = cc.criterion_id AND cr.name = v.criterion_name;

-- Заключение нового назначения (1 строка), вносится до ручных отмен
INSERT INTO grants.conclusion (assignment_id, body, recommendation, concluded_at)
SELECT asg.assignment_id,
       'Библиотека полезна, однако план проверки доступности требует дополнения. Рекомендую после доработки.',
       'рекомендовать с доработкой',
       DATE '2026-04-08'
FROM grants.expert e
JOIN grants.grant_application a ON a.reg_number = 'VS-26-006'
JOIN grants.assignment asg ON asg.expert_id = e.expert_id AND asg.application_id = a.application_id
WHERE e.email = 'zaitseva.e@example.invalid';

-- Шаг 3. Ручные отмены (2 обновления): эксперт отказался и поздняя отмена после заключения.
-- Отменённое назначение эксперта на VS-26-007: оценок нет.
UPDATE grants.assignment
SET cancelled_at = DATE '2026-04-02'
WHERE assignment_id = (
    SELECT asg.assignment_id
    FROM grants.assignment asg
    JOIN grants.expert e ON e.expert_id = asg.expert_id
    JOIN grants.grant_application a ON a.application_id = asg.application_id
    WHERE e.email = 'karpov.n@example.invalid' AND a.reg_number = 'VS-26-007'
);

-- Поздняя отмена дополнительного назначения на VS-26-002: оценки и заключение остаются.
UPDATE grants.assignment
SET cancelled_at = DATE '2026-05-10'
WHERE assignment_id = (
    SELECT asg.assignment_id
    FROM grants.assignment asg
    JOIN grants.expert e ON e.expert_id = asg.expert_id
    JOIN grants.grant_application a ON a.application_id = asg.application_id
    WHERE e.email = 'lebedeva.i@example.invalid' AND a.reg_number = 'VS-26-002'
);

COMMIT;
-- КОНЕЦ ФАЙЛА: 05d_seed_conflicts_cancel.sql