-- Версия 1.0, этап 3
SET search_path TO grants;

BEGIN;

-- Шаг 1. Конфликты ДО назначений (3 строки).
-- Э8-B4 допущено с декларацией: не блокирует будущее назначение.
-- Э9-C3 и Э2-C3 блокирующие: по заявке C3 назначений не будет.
INSERT INTO grants.conflict_of_interest (expert_id, application_id, result, detected_at, considered_at)
SELECT e.expert_id, a.application_id, v.result, v.detected_at, v.considered_at
FROM (VALUES
 ('zaitseva.e@example.invalid', 'LT-26-004', 'допущено с декларацией', DATE '2026-06-20', DATE '2026-06-25'),
 ('karpov.n@example.invalid', 'OS-26-003', 'ожидает рассмотрения', DATE '2026-10-18', NULL::date),
 ('belova.m@example.invalid', 'OS-26-003', 'отвод', DATE '2026-10-18', DATE '2026-10-22')
) AS v(email, reg_number, result, detected_at, considered_at)
JOIN grants.expert e ON e.email = v.email
JOIN grants.grant_application a ON a.reg_number = v.reg_number;

-- Основания конфликтов сразу после их вставки (4 строки)
INSERT INTO grants.conflict_basis (conflict_id, basis_type_id)
SELECT c.conflict_id, bt.basis_type_id
FROM (VALUES
 ('zaitseva.e@example.invalid', 'LT-26-004', 'Совместная публикация'),
 ('zaitseva.e@example.invalid', 'LT-26-004', 'Совместная работа в прошлом'),
 ('karpov.n@example.invalid', 'OS-26-003', 'Участие в подготовке заявки'),
 ('belova.m@example.invalid', 'OS-26-003', 'Финансовая заинтересованность')
) AS v(email, reg_number, basis_name)
JOIN grants.expert e ON e.email = v.email
JOIN grants.grant_application a ON a.reg_number = v.reg_number
JOIN grants.conflict_of_interest c ON c.expert_id = e.expert_id AND c.application_id = a.application_id
JOIN grants.conflict_basis_type bt ON bt.name = v.basis_name;

-- Шаг 2. Назначения, этап 1 (29 строк), все с пустой датой отмены.
-- Дата отмены появится только в файле 05d: часть отменит триггер, часть задаётся вручную.
INSERT INTO grants.assignment (expert_id, application_id, type, assigned_at)
SELECT e.expert_id, a.application_id, v.type, v.assigned_at
FROM (VALUES
 ('zhukov.a@example.invalid', 'VS-26-001', 'основная', DATE '2026-03-02'),
 ('zaitseva.e@example.invalid', 'VS-26-001', 'основная', DATE '2026-03-02'),
 ('andreev.p@example.invalid', 'VS-26-002', 'основная', DATE '2026-03-02'),
 ('belova.m@example.invalid', 'VS-26-002', 'основная', DATE '2026-03-02'),
 ('lebedeva.i@example.invalid', 'VS-26-002', 'дополнительная', DATE '2026-04-10'),
 ('voronov.i@example.invalid', 'VS-26-003', 'основная', DATE '2026-03-02'),
 ('grigorieva.o@example.invalid', 'VS-26-003', 'основная', DATE '2026-03-02'),
 ('zaitseva.e@example.invalid', 'VS-26-003', 'дополнительная', DATE '2026-04-01'),
 ('dyakov.s@example.invalid', 'VS-26-004', 'основная', DATE '2026-03-02'),
 ('egorova.a@example.invalid', 'VS-26-004', 'основная', DATE '2026-03-02'),
 ('karpov.n@example.invalid', 'VS-26-005', 'основная', DATE '2026-03-02'),
 ('grigorieva.o@example.invalid', 'VS-26-005', 'основная', DATE '2026-03-02'),
 ('lebedeva.i@example.invalid', 'VS-26-006', 'основная', DATE '2026-03-02'),
 ('zhukov.a@example.invalid', 'VS-26-006', 'основная', DATE '2026-03-02'),
 ('dyakov.s@example.invalid', 'VS-26-007', 'основная', DATE '2026-03-02'),
 ('karpov.n@example.invalid', 'VS-26-007', 'основная', DATE '2026-03-02'),
 ('andreev.p@example.invalid', 'LT-26-001', 'основная', DATE '2026-07-01'),
 ('egorova.a@example.invalid', 'LT-26-001', 'основная', DATE '2026-07-01'),
 ('belova.m@example.invalid', 'LT-26-002', 'основная', DATE '2026-07-01'),
 ('karpov.n@example.invalid', 'LT-26-002', 'основная', DATE '2026-07-01'),
 ('zhukov.a@example.invalid', 'LT-26-003', 'основная', DATE '2026-07-01'),
 ('lebedeva.i@example.invalid', 'LT-26-003', 'основная', DATE '2026-07-01'),
 ('voronov.i@example.invalid', 'LT-26-004', 'основная', DATE '2026-07-01'),
 ('zaitseva.e@example.invalid', 'LT-26-004', 'основная', DATE '2026-07-01'),
 ('dyakov.s@example.invalid', 'LT-26-005', 'основная', DATE '2026-07-01'),
 ('egorova.a@example.invalid', 'LT-26-005', 'основная', DATE '2026-07-01'),
 ('zhukov.a@example.invalid', 'OS-26-001', 'основная', DATE '2026-10-12'),
 ('lebedeva.i@example.invalid', 'OS-26-001', 'основная', DATE '2026-10-12'),
 ('voronov.i@example.invalid', 'OS-26-002', 'основная', DATE '2026-10-12')
) AS v(email, reg_number, type, assigned_at)
JOIN grants.expert e ON e.email = v.email
JOIN grants.grant_application a ON a.reg_number = v.reg_number;

COMMIT;
-- КОНЕЦ ФАЙЛА: 05b_seed_assignments.sql