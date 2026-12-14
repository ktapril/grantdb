-- Версия 1.0, этап 3
SET search_path TO grants;

BEGIN;

-- Шаг 1. Оценки (83 строки), вносятся до заключений и до отмен назначений.
-- Комментарий заполняется только для баллов 4 и ниже и 9 и выше.
-- Критерий конкурса определяется конкурсом заявки и названием критерия.
INSERT INTO grants.score (assignment_id, comp_criterion_id, points, comment_text)
SELECT asg.assignment_id, cc.comp_criterion_id, v.points, v.comment_text
FROM (VALUES
 ('zhukov.a@example.invalid', 'VS-26-001', 'Актуальность и значимость', 8, NULL::text),
 ('zhukov.a@example.invalid', 'VS-26-001', 'Новизна подхода', 7, NULL),
 ('zhukov.a@example.invalid', 'VS-26-001', 'Обоснованность методики', 9, 'Методика проработана очень убедительно.'),
 ('zhukov.a@example.invalid', 'VS-26-001', 'Реализуемость и риски', 6, NULL),
 ('zaitseva.e@example.invalid', 'VS-26-001', 'Актуальность и значимость', 9, 'Задача крайне важна для отрасли.'),
 ('zaitseva.e@example.invalid', 'VS-26-001', 'Новизна подхода', 7, NULL),
 ('zaitseva.e@example.invalid', 'VS-26-001', 'Обоснованность методики', 8, NULL),
 ('zaitseva.e@example.invalid', 'VS-26-001', 'Реализуемость и риски', 7, NULL),
 ('andreev.p@example.invalid', 'VS-26-002', 'Актуальность и значимость', 7, NULL),
 ('andreev.p@example.invalid', 'VS-26-002', 'Новизна подхода', 6, NULL),
 ('andreev.p@example.invalid', 'VS-26-002', 'Обоснованность методики', 8, NULL),
 ('andreev.p@example.invalid', 'VS-26-002', 'Реализуемость и риски', 7, NULL),
 ('belova.m@example.invalid', 'VS-26-002', 'Актуальность и значимость', 7, NULL),
 ('belova.m@example.invalid', 'VS-26-002', 'Новизна подхода', 8, NULL),
 ('belova.m@example.invalid', 'VS-26-002', 'Обоснованность методики', 8, NULL),
 ('belova.m@example.invalid', 'VS-26-002', 'Реализуемость и риски', 9, 'План работ выглядит полностью выполнимым.'),
 ('lebedeva.i@example.invalid', 'VS-26-002', 'Актуальность и значимость', 3, 'Актуальность задачи не показана.'),
 ('lebedeva.i@example.invalid', 'VS-26-002', 'Новизна подхода', 3, 'Новизна решения не обоснована.'),
 ('lebedeva.i@example.invalid', 'VS-26-002', 'Обоснованность методики', 4, 'Методика описана слишком общо.'),
 ('lebedeva.i@example.invalid', 'VS-26-002', 'Реализуемость и риски', 4, 'Сроки и ресурсы вызывают сомнения.'),
 ('voronov.i@example.invalid', 'VS-26-003', 'Актуальность и значимость', 6, NULL),
 ('voronov.i@example.invalid', 'VS-26-003', 'Новизна подхода', 5, NULL),
 ('voronov.i@example.invalid', 'VS-26-003', 'Обоснованность методики', 7, NULL),
 ('voronov.i@example.invalid', 'VS-26-003', 'Реализуемость и риски', 6, NULL),
 ('grigorieva.o@example.invalid', 'VS-26-003', 'Актуальность и значимость', 8, NULL),
 ('grigorieva.o@example.invalid', 'VS-26-003', 'Новизна подхода', 6, NULL),
 ('grigorieva.o@example.invalid', 'VS-26-003', 'Обоснованность методики', 7, NULL),
 ('grigorieva.o@example.invalid', 'VS-26-003', 'Реализуемость и риски', 8, NULL),
 ('zaitseva.e@example.invalid', 'VS-26-003', 'Актуальность и значимость', 7, NULL),
 ('zaitseva.e@example.invalid', 'VS-26-003', 'Новизна подхода', 8, NULL),
 ('zaitseva.e@example.invalid', 'VS-26-003', 'Обоснованность методики', 7, NULL),
 ('zaitseva.e@example.invalid', 'VS-26-003', 'Реализуемость и риски', 7, NULL),
 ('dyakov.s@example.invalid', 'VS-26-004', 'Актуальность и значимость', 9, 'Тема исключительно актуальна.'),
 ('dyakov.s@example.invalid', 'VS-26-004', 'Новизна подхода', 8, NULL),
 ('dyakov.s@example.invalid', 'VS-26-004', 'Обоснованность методики', 9, 'Методика корректна и детальна.'),
 ('dyakov.s@example.invalid', 'VS-26-004', 'Реализуемость и риски', 8, NULL),
 ('egorova.a@example.invalid', 'VS-26-004', 'Актуальность и значимость', 9, 'Задача значима для всего региона.'),
 ('egorova.a@example.invalid', 'VS-26-004', 'Новизна подхода', 9, 'Подход оригинален и хорошо аргументирован.'),
 ('egorova.a@example.invalid', 'VS-26-004', 'Обоснованность методики', 9, 'Методика проработана образцово.'),
 ('egorova.a@example.invalid', 'VS-26-004', 'Реализуемость и риски', 9, 'Риски учтены исчерпывающе.'),
 ('karpov.n@example.invalid', 'VS-26-005', 'Актуальность и значимость', 7, NULL),
 ('karpov.n@example.invalid', 'VS-26-005', 'Новизна подхода', 7, NULL),
 ('karpov.n@example.invalid', 'VS-26-005', 'Обоснованность методики', 8, NULL),
 ('karpov.n@example.invalid', 'VS-26-005', 'Реализуемость и риски', 8, NULL),
 ('grigorieva.o@example.invalid', 'VS-26-005', 'Актуальность и значимость', 3, 'Актуальность раскрыта слабо.'),
 ('grigorieva.o@example.invalid', 'VS-26-005', 'Новизна подхода', 4, 'Новизна требует уточнения.'),
 ('lebedeva.i@example.invalid', 'VS-26-006', 'Актуальность и значимость', 4, 'Значимость задачи показана недостаточно.'),
 ('lebedeva.i@example.invalid', 'VS-26-006', 'Новизна подхода', 5, NULL),
 ('zhukov.a@example.invalid', 'VS-26-006', 'Актуальность и значимость', 7, NULL),
 ('zhukov.a@example.invalid', 'VS-26-006', 'Новизна подхода', 8, NULL),
 ('zhukov.a@example.invalid', 'VS-26-006', 'Обоснованность методики', 6, NULL),
 ('zhukov.a@example.invalid', 'VS-26-006', 'Реализуемость и риски', 7, NULL),
 ('dyakov.s@example.invalid', 'VS-26-007', 'Актуальность и значимость', 6, NULL),
 ('dyakov.s@example.invalid', 'VS-26-007', 'Новизна подхода', 7, NULL),
 ('dyakov.s@example.invalid', 'VS-26-007', 'Обоснованность методики', 6, NULL),
 ('dyakov.s@example.invalid', 'VS-26-007', 'Реализуемость и риски', 5, NULL),
 ('andreev.p@example.invalid', 'LT-26-001', 'Актуальность и значимость', 8, NULL),
 ('andreev.p@example.invalid', 'LT-26-001', 'Реализуемость и риски', 7, NULL),
 ('andreev.p@example.invalid', 'LT-26-001', 'Квалификация команды', 9, 'Команда отлично подготовлена.'),
 ('egorova.a@example.invalid', 'LT-26-001', 'Актуальность и значимость', 8, NULL),
 ('egorova.a@example.invalid', 'LT-26-001', 'Реализуемость и риски', 9, 'План работ полностью реалистичен.'),
 ('egorova.a@example.invalid', 'LT-26-001', 'Квалификация команды', 7, NULL),
 ('belova.m@example.invalid', 'LT-26-002', 'Актуальность и значимость', 6, NULL),
 ('belova.m@example.invalid', 'LT-26-002', 'Реализуемость и риски', 6, NULL),
 ('belova.m@example.invalid', 'LT-26-002', 'Квалификация команды', 7, NULL),
 ('karpov.n@example.invalid', 'LT-26-002', 'Актуальность и значимость', 8, NULL),
 ('karpov.n@example.invalid', 'LT-26-002', 'Реализуемость и риски', 8, NULL),
 ('karpov.n@example.invalid', 'LT-26-002', 'Квалификация команды', 7, NULL),
 ('zhukov.a@example.invalid', 'LT-26-003', 'Актуальность и значимость', 9, 'Задача очень важна для практики.'),
 ('zhukov.a@example.invalid', 'LT-26-003', 'Реализуемость и риски', 8, NULL),
 ('zhukov.a@example.invalid', 'LT-26-003', 'Квалификация команды', 8, NULL),
 ('lebedeva.i@example.invalid', 'LT-26-003', 'Актуальность и значимость', 9, 'Актуальность подтверждена полностью.'),
 ('lebedeva.i@example.invalid', 'LT-26-003', 'Реализуемость и риски', 9, 'Реализуемость не вызывает сомнений.'),
 ('lebedeva.i@example.invalid', 'LT-26-003', 'Квалификация команды', 9, 'Квалификация команды на высоте.'),
 ('voronov.i@example.invalid', 'LT-26-004', 'Актуальность и значимость', 7, NULL),
 ('voronov.i@example.invalid', 'LT-26-004', 'Реализуемость и риски', 6, NULL),
 ('voronov.i@example.invalid', 'LT-26-004', 'Квалификация команды', 8, NULL),
 ('zaitseva.e@example.invalid', 'LT-26-004', 'Актуальность и значимость', 5, NULL),
 ('zaitseva.e@example.invalid', 'LT-26-004', 'Реализуемость и риски', 6, NULL),
 ('zaitseva.e@example.invalid', 'LT-26-004', 'Квалификация команды', 6, NULL),
 ('dyakov.s@example.invalid', 'LT-26-005', 'Актуальность и значимость', 7, NULL),
 ('dyakov.s@example.invalid', 'LT-26-005', 'Реализуемость и риски', 8, NULL),
 ('dyakov.s@example.invalid', 'LT-26-005', 'Квалификация команды', 6, NULL)
) AS v(email, reg_number, criterion_name, points, comment_text)
JOIN grants.expert e ON e.email = v.email
JOIN grants.grant_application a ON a.reg_number = v.reg_number
JOIN grants.assignment asg ON asg.expert_id = e.expert_id AND asg.application_id = a.application_id
JOIN grants.competition_criterion cc ON cc.competition_id = a.competition_id
JOIN grants.criterion cr ON cr.criterion_id = cc.criterion_id AND cr.name = v.criterion_name;

-- Шаг 2. Заключения (21 строка): только при полном наборе оценок, сумме весов 100
-- и отсутствии блокирующего конфликта у пары. Заключения вносятся до отмен назначений.
INSERT INTO grants.conclusion (assignment_id, body, recommendation, concluded_at)
SELECT asg.assignment_id, v.body, v.recommendation, v.concluded_at
FROM (VALUES
 ('zhukov.a@example.invalid', 'VS-26-001', 'Заявка хорошо проработана и соответствует задачам конкурса. Поддерживаю выделение гранта.', 'рекомендовать', DATE '2026-03-23'),
 ('zaitseva.e@example.invalid', 'VS-26-001', 'Тема актуальна, план работ убедителен. Рекомендую поддержать проект.', 'рекомендовать', DATE '2026-03-23'),
 ('andreev.p@example.invalid', 'VS-26-002', 'Идея полезная, но методику стоит уточнить. Поддерживаю при условии доработки.', 'рекомендовать с доработкой', DATE '2026-03-23'),
 ('belova.m@example.invalid', 'VS-26-002', 'Заявка выглядит цельной и выполнимой. Рекомендую к финансированию.', 'рекомендовать', DATE '2026-03-23'),
 ('lebedeva.i@example.invalid', 'VS-26-002', 'Основные разделы раскрыты слабо, бюджет не обоснован. В текущем виде поддержать не могу.', 'не рекомендовать', DATE '2026-04-20'),
 ('voronov.i@example.invalid', 'VS-26-003', 'Замысел интересен, но план распространения результатов требует детализации. Рекомендую после доработки.', 'рекомендовать с доработкой', DATE '2026-03-23'),
 ('grigorieva.o@example.invalid', 'VS-26-003', 'Проект полезен для школы, стоит уточнить расписание занятий. Поддерживаю с доработкой.', 'рекомендовать с доработкой', DATE '2026-03-23'),
 ('zaitseva.e@example.invalid', 'VS-26-003', 'Идея жизнеспособна, но описание аудитории слишком общее. Рекомендую после уточнения.', 'рекомендовать с доработкой', DATE '2026-04-15'),
 ('dyakov.s@example.invalid', 'VS-26-004', 'Заявка сильная по всем разделам, риски учтены. Рекомендую поддержать.', 'рекомендовать', DATE '2026-03-23'),
 ('egorova.a@example.invalid', 'VS-26-004', 'Отличная проработка задачи и методики. Полностью поддерживаю заявку.', 'рекомендовать', DATE '2026-03-23'),
 ('karpov.n@example.invalid', 'VS-26-005', 'Социальный эффект очевиден, команда опытна. Рекомендую к поддержке.', 'рекомендовать', DATE '2026-03-23'),
 ('zhukov.a@example.invalid', 'VS-26-006', 'Техническая часть хороша, но методику тестирования стоит дополнить. Поддерживаю с доработкой.', 'рекомендовать с доработкой', DATE '2026-03-23'),
 ('dyakov.s@example.invalid', 'VS-26-007', 'Экологическая польза ясна, план работ требует уточнения сроков. Рекомендую после доработки.', 'рекомендовать с доработкой', DATE '2026-03-23'),
 ('andreev.p@example.invalid', 'LT-26-001', 'Проект реалистичен и востребован пациентами. Рекомендую выделить грант.', 'рекомендовать', DATE '2026-07-22'),
 ('egorova.a@example.invalid', 'LT-26-001', 'План сопровождения продуман, команда готова. Поддерживаю заявку.', 'рекомендовать', DATE '2026-07-22'),
 ('belova.m@example.invalid', 'LT-26-002', 'Идея нужная, но смету стоит пересчитать. Рекомендую после доработки.', 'рекомендовать с доработкой', DATE '2026-07-22'),
 ('karpov.n@example.invalid', 'LT-26-002', 'Заявка понятна и выполнима, эффект для района заметен. Рекомендую поддержать.', 'рекомендовать', DATE '2026-07-22'),
 ('zhukov.a@example.invalid', 'LT-26-003', 'Инструменты востребованы, реализация посильна. Поддерживаю выделение средств.', 'рекомендовать', DATE '2026-07-22'),
 ('lebedeva.i@example.invalid', 'LT-26-003', 'Очень сильная заявка по всем критериям. Рекомендую к финансированию.', 'рекомендовать', DATE '2026-07-22'),
 ('voronov.i@example.invalid', 'LT-26-004', 'Курс полезен, но программу стоит согласовать со школами. Рекомендую с доработкой.', 'рекомендовать с доработкой', DATE '2026-07-22'),
 ('zaitseva.e@example.invalid', 'LT-26-004', 'Заявка сырая: цель размыта, показатели не заданы. Поддержать не могу.', 'не рекомендовать', DATE '2026-07-22')
) AS v(email, reg_number, body, recommendation, concluded_at)
JOIN grants.expert e ON e.email = v.email
JOIN grants.grant_application a ON a.reg_number = v.reg_number
JOIN grants.assignment asg ON asg.expert_id = e.expert_id AND asg.application_id = a.application_id;

COMMIT;
-- КОНЕЦ ФАЙЛА: 05c_seed_scores.sql