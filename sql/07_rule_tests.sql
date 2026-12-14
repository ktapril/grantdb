-- Версия 1.0, этап 2
SET search_path TO grants;

BEGIN;

-- Итоговая таблица результатов тестов: строки добавляются по мере выполнения проверок
CREATE TEMP TABLE test_results (
    test_id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    description text NOT NULL,
    passed boolean NOT NULL
);

-- Вспомогательная функция 1: ожидается ошибка, текст которой начинается с идентификатора правила.
-- Оператор выполняется во внутреннем блоке с перехватом ошибки, поэтому файл не прерывается.
CREATE FUNCTION pg_temp.fn_expect_error(p_rule text, p_description text, p_sql text)
RETURNS void
LANGUAGE plpgsql
AS $fn$
DECLARE
    v_message text;
    v_caught boolean := false;
BEGIN
    BEGIN
        EXECUTE p_sql;
    EXCEPTION WHEN OTHERS THEN
        v_caught := true;
        v_message := SQLERRM;
    END;

    IF v_caught AND starts_with(v_message, '[' || p_rule || ']') THEN
        INSERT INTO pg_temp.test_results (description, passed) VALUES (p_description, true);
    ELSE
        INSERT INTO pg_temp.test_results (description, passed)
        VALUES (p_description || ' | ожидалась ошибка [' || p_rule || '], фактически: '
                || CASE WHEN v_caught THEN v_message ELSE 'ошибки не было' END, false);
    END IF;
END
$fn$;

-- Вспомогательная функция 2: ожидается успешное выполнение оператора без ошибки.
CREATE FUNCTION pg_temp.fn_expect_ok(p_description text, p_sql text)
RETURNS void
LANGUAGE plpgsql
AS $fn$
DECLARE
    v_message text;
    v_caught boolean := false;
BEGIN
    BEGIN
        EXECUTE p_sql;
    EXCEPTION WHEN OTHERS THEN
        v_caught := true;
        v_message := SQLERRM;
    END;

    IF v_caught THEN
        INSERT INTO pg_temp.test_results (description, passed)
        VALUES (p_description || ' | ожидалось успешное выполнение, фактически ошибка: ' || v_message, false);
    ELSE
        INSERT INTO pg_temp.test_results (description, passed) VALUES (p_description, true);
    END IF;
END
$fn$;

-- Тестовый блок: справочные данные, сценарии и проверки представлений.
-- Все данные создаются внутри транзакции с префиксом TEST-, в конце файла ROLLBACK.
DO $tests$
DECLARE
    v_dir integer;
    v_c1 integer; v_c2 integer; v_c3 integer;
    v_k1 integer; v_k2 integer; v_k3 integer; v_k4 integer; v_k5 integer;
    v_cc1 integer; v_cc2 integer; v_cc3 integer; v_cc4 integer; v_cc5 integer;
    v_e1 integer; v_e2 integer; v_e3 integer;
    v_bt integer;
    v_apps integer[];
    v_as integer[];
    v_app integer;
    v_aid integer;
    i integer;
BEGIN
    -- Справочник: одно направление
    INSERT INTO grants.direction (name) VALUES ('TEST-Направление 1')
    RETURNING direction_id INTO v_dir;

    -- Три конкурса: C1 (60+40), C2 (100), C3 (50+30, сумма 80)
    INSERT INTO grants.competition (name, period_start, period_end)
    VALUES ('TEST-Конкурс C1', DATE '2026-01-01', DATE '2026-12-31')
    RETURNING competition_id INTO v_c1;

    INSERT INTO grants.competition (name, period_start, period_end)
    VALUES ('TEST-Конкурс C2', DATE '2026-01-01', DATE '2026-12-31')
    RETURNING competition_id INTO v_c2;

    INSERT INTO grants.competition (name, period_start, period_end)
    VALUES ('TEST-Конкурс C3', DATE '2026-01-01', DATE '2026-12-31')
    RETURNING competition_id INTO v_c3;

    -- Пять критериев
    INSERT INTO grants.criterion (name, description) VALUES ('TEST-Критерий 1', 'TEST-Описание критерия 1')
    RETURNING criterion_id INTO v_k1;
    INSERT INTO grants.criterion (name, description) VALUES ('TEST-Критерий 2', 'TEST-Описание критерия 2')
    RETURNING criterion_id INTO v_k2;
    INSERT INTO grants.criterion (name, description) VALUES ('TEST-Критерий 3', 'TEST-Описание критерия 3')
    RETURNING criterion_id INTO v_k3;
    INSERT INTO grants.criterion (name, description) VALUES ('TEST-Критерий 4', 'TEST-Описание критерия 4')
    RETURNING criterion_id INTO v_k4;
    INSERT INTO grants.criterion (name, description) VALUES ('TEST-Критерий 5', 'TEST-Описание критерия 5')
    RETURNING criterion_id INTO v_k5;

    -- Критерии конкурсов: C1 = 60+40, C2 = 100, C3 = 50+30
    INSERT INTO grants.competition_criterion (competition_id, criterion_id, weight)
    VALUES (v_c1, v_k1, 60) RETURNING comp_criterion_id INTO v_cc1;
    INSERT INTO grants.competition_criterion (competition_id, criterion_id, weight)
    VALUES (v_c1, v_k2, 40) RETURNING comp_criterion_id INTO v_cc2;
    INSERT INTO grants.competition_criterion (competition_id, criterion_id, weight)
    VALUES (v_c2, v_k3, 100) RETURNING comp_criterion_id INTO v_cc3;
    INSERT INTO grants.competition_criterion (competition_id, criterion_id, weight)
    VALUES (v_c3, v_k4, 50) RETURNING comp_criterion_id INTO v_cc4;
    INSERT INTO grants.competition_criterion (competition_id, criterion_id, weight)
    VALUES (v_c3, v_k5, 30) RETURNING comp_criterion_id INTO v_cc5;

    -- Три эксперта
    INSERT INTO grants.expert (last_name, first_name, middle_name, organization, email)
    VALUES ('TEST-Фамилия 1', 'TEST-Имя 1', 'TEST-Отчество 1', 'TEST-Организация Э1', 'TEST-e1@example.invalid')
    RETURNING expert_id INTO v_e1;
    INSERT INTO grants.expert (last_name, first_name, middle_name, organization, email)
    VALUES ('TEST-Фамилия 2', 'TEST-Имя 2', NULL, 'TEST-Организация Э2', 'TEST-e2@example.invalid')
    RETURNING expert_id INTO v_e2;
    INSERT INTO grants.expert (last_name, first_name, middle_name, organization, email)
    VALUES ('TEST-Фамилия 3', 'TEST-Имя 3', NULL, 'TEST-Организация Э3', 'TEST-e3@example.invalid')
    RETURNING expert_id INTO v_e3;

    -- Тип основания конфликта
    INSERT INTO grants.conflict_basis_type (name) VALUES ('TEST-Основание конфликта 1')
    RETURNING basis_type_id INTO v_bt;

    -- Заявки: у каждого сценария своя заявка. Заявка 30 относится к C3, заявка 33 к C2, остальные к C1.
    FOR i IN 1..45 LOOP
        INSERT INTO grants.grant_application (reg_number, title, applicant_org, competition_id, direction_id)
        VALUES ('TEST-APP-' || lpad(i::text, 2, '0'),
                'TEST-Заявка ' || lpad(i::text, 2, '0'),
                'TEST-Организация ' || lpad(i::text, 2, '0'),
                CASE WHEN i = 30 THEN v_c3 WHEN i = 33 THEN v_c2 ELSE v_c1 END,
                v_dir)
        RETURNING application_id INTO v_app;
        v_apps[i] := v_app;
    END LOOP;

    -- Конфликты, которые должны существовать до создания назначений
    INSERT INTO grants.conflict_of_interest (expert_id, application_id, result, detected_at, considered_at) VALUES
     (v_e1, v_apps[4],  'ожидает рассмотрения',      DATE '2026-02-01', NULL),
     (v_e1, v_apps[5],  'отвод',                     DATE '2026-02-01', DATE '2026-02-10'),
     (v_e1, v_apps[37], 'допущено с декларацией',    DATE '2026-02-01', DATE '2026-02-10'),
     (v_e1, v_apps[42], 'допущено с декларацией',    DATE '2026-02-01', DATE '2026-02-10');

    -- Назначения: все действующие на момент создания, дата назначения 2026-03-01
    INSERT INTO grants.assignment (expert_id, application_id, type, assigned_at) VALUES
     (v_e1, v_apps[1],  'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[2],  'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[6],  'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[10], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[11], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[12], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[13], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[14], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[15], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[16], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[17], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[18], 'основная',        DATE '2026-03-01'),
     (v_e2, v_apps[19], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[20], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[21], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[22], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[23], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[24], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[25], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[26], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[27], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[28], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[29], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[30], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[31], 'основная',        DATE '2026-03-01'),
     (v_e2, v_apps[32], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[33], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[34], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[35], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[38], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[39], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[40], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[41], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[42], 'основная',        DATE '2026-03-01'),
     (v_e1, v_apps[43], 'основная',        DATE '2026-03-01'),
     (v_e2, v_apps[45], 'дополнительная',  DATE '2026-03-01');

    -- Массив идентификаторов назначений: индекс равен номеру заявки, NULL если назначения нет
    FOR i IN 1..45 LOOP
        v_aid := NULL;
        SELECT assignment_id INTO v_aid FROM grants.assignment WHERE application_id = v_apps[i];
        v_as[i] := v_aid;
    END LOOP;

    -- Оценки: создаются до заключений и до отмены назначений
    INSERT INTO grants.score (assignment_id, comp_criterion_id, points, comment_text) VALUES
     (v_as[11], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[12], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[13], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[14], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[14], v_cc2, 7, 'TEST-Комментарий'),
     (v_as[15], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[15], v_cc2, 7, 'TEST-Комментарий'),
     (v_as[16], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[16], v_cc2, 7, 'TEST-Комментарий'),
     (v_as[24], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[24], v_cc2, 7, 'TEST-Комментарий'),
     (v_as[26], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[26], v_cc2, 7, 'TEST-Комментарий'),
     (v_as[27], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[27], v_cc2, 7, 'TEST-Комментарий'),
     (v_as[28], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[28], v_cc2, 7, 'TEST-Комментарий'),
     (v_as[31], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[31], v_cc2, 7, 'TEST-Комментарий'),
     (v_as[41], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[41], v_cc2, 7, 'TEST-Комментарий'),
     (v_as[42], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[42], v_cc2, 7, 'TEST-Комментарий'),
     (v_as[43], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[43], v_cc2, 7, 'TEST-Комментарий'),
     (v_as[45], v_cc1, 6, 'TEST-Комментарий'),
     (v_as[45], v_cc2, 6, 'TEST-Комментарий'),
     (v_as[29], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[18], v_cc1, 6, 'TEST-Комментарий'),
     (v_as[20], v_cc1, 6, 'TEST-Комментарий'),
     (v_as[21], v_cc1, 6, 'TEST-Комментарий'),
     (v_as[23], v_cc1, 6, 'TEST-Комментарий'),
     (v_as[39], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[40], v_cc1, 5, 'TEST-Комментарий'),
     (v_as[30], v_cc4, 5, 'TEST-Комментарий'),
     (v_as[30], v_cc5, 5, 'TEST-Комментарий'),
     (v_as[33], v_cc3, 7, 'TEST-Комментарий');

    -- Заключения: создаются при действующих назначениях, полном наборе оценок и сумме весов 100
    INSERT INTO grants.conclusion (assignment_id, body, recommendation, concluded_at) VALUES
     (v_as[14], 'TEST-Заключение 14', 'рекомендовать', DATE '2026-03-20'),
     (v_as[15], 'TEST-Заключение 15', 'рекомендовать', DATE '2026-03-20'),
     (v_as[16], 'TEST-Заключение 16', 'рекомендовать', DATE '2026-03-20'),
     (v_as[24], 'TEST-Заключение 24', 'рекомендовать', DATE '2026-03-20'),
     (v_as[26], 'TEST-Заключение 26', 'рекомендовать', DATE '2026-03-20'),
     (v_as[31], 'TEST-Заключение 31', 'рекомендовать', DATE '2026-03-20'),
     (v_as[33], 'TEST-Заключение 33', 'рекомендовать', DATE '2026-03-15'),
     (v_as[43], 'TEST-Заключение 43', 'рекомендовать', DATE '2026-03-20'),
     (v_as[45], 'TEST-Заключение 45', 'рекомендовать', DATE '2026-03-20');

    -- Отмена части назначений: даты отмены не раньше дат назначения
    UPDATE grants.assignment
    SET cancelled_at = CASE application_id
                           WHEN v_apps[6]  THEN DATE '2026-03-05'
                           WHEN v_apps[26] THEN DATE '2026-03-25'
                           WHEN v_apps[33] THEN DATE '2026-03-20'
                           ELSE DATE '2026-03-10'
                       END
    WHERE application_id IN (v_apps[6], v_apps[11], v_apps[12], v_apps[13], v_apps[22],
                             v_apps[25], v_apps[26], v_apps[33], v_apps[35]);

    -- Конфликты, которые создаются после назначений
    INSERT INTO grants.conflict_of_interest (expert_id, application_id, result, detected_at, considered_at) VALUES
     (v_e1, v_apps[6],  'ожидает рассмотрения', DATE '2026-03-06', NULL),
     (v_e1, v_apps[7],  'ожидает рассмотрения', DATE '2026-02-01', NULL),
     (v_e1, v_apps[8],  'ожидает рассмотрения', DATE '2026-02-01', NULL),
     (v_e1, v_apps[10], 'ожидает рассмотрения', DATE '2026-02-01', NULL),
     (v_e1, v_apps[28], 'ожидает рассмотрения', DATE '2026-03-05', NULL);

    -- Основания конфликтов для справочной целостности данных
    INSERT INTO grants.conflict_basis (conflict_id, basis_type_id)
    SELECT conflict_id, v_bt FROM grants.conflict_of_interest WHERE expert_id = v_e1;

    -- S1: успешное создание назначения
    PERFORM pg_temp.fn_expect_ok('S1: создание действующего назначения',
        format('INSERT INTO grants.assignment (expert_id, application_id, type, assigned_at) VALUES (%s, %s, %L, DATE %L)',
               v_e1, v_apps[36], 'основная', '2026-03-01'));
    v_aid := NULL;
    SELECT assignment_id INTO v_aid FROM grants.assignment WHERE application_id = v_apps[36];
    v_as[36] := v_aid;

    -- T1.1: неизменность пары эксперт-заявка в назначении
    PERFORM pg_temp.fn_expect_error('T1.1', 'T1.1a: смена expert_id у назначения',
        format('UPDATE grants.assignment SET expert_id = %s WHERE assignment_id = %s', v_e2, v_as[1]));
    PERFORM pg_temp.fn_expect_error('T1.1', 'T1.1b: смена application_id у назначения',
        format('UPDATE grants.assignment SET application_id = %s WHERE assignment_id = %s', v_apps[3], v_as[2]));

    -- T1.2: запрет действующего назначения при блокирующем конфликте
    PERFORM pg_temp.fn_expect_error('T1.2', 'T1.2a: вставка действующего назначения при конфликте ожидает рассмотрения',
        format('INSERT INTO grants.assignment (expert_id, application_id, type, assigned_at) VALUES (%s, %s, %L, DATE %L)',
               v_e1, v_apps[4], 'основная', '2026-03-01'));
    PERFORM pg_temp.fn_expect_error('T1.2', 'T1.2b: вставка действующего назначения при конфликте отвод',
        format('INSERT INTO grants.assignment (expert_id, application_id, type, assigned_at) VALUES (%s, %s, %L, DATE %L)',
               v_e1, v_apps[5], 'основная', '2026-03-01'));
    PERFORM pg_temp.fn_expect_error('T1.2', 'T1.2c: снятие отмены при конфликте ожидает рассмотрения',
        format('UPDATE grants.assignment SET cancelled_at = NULL WHERE assignment_id = %s', v_as[6]));

    -- T2.1: неизменность пары эксперт-заявка в конфликте
    PERFORM pg_temp.fn_expect_error('T2.1', 'T2.1a: смена expert_id в конфликте',
        format('UPDATE grants.conflict_of_interest SET expert_id = %s WHERE expert_id = %s AND application_id = %s',
               v_e3, v_e1, v_apps[7]));
    PERFORM pg_temp.fn_expect_error('T2.1', 'T2.1b: смена application_id в конфликте',
        format('UPDATE grants.conflict_of_interest SET application_id = %s WHERE expert_id = %s AND application_id = %s',
               v_apps[9], v_e1, v_apps[8]));

    -- T2.2: отвод с датой рассмотрения раньше даты назначения.
    -- Дата выявления 2026-02-01 не позже даты рассмотрения 2026-02-15, поэтому CHECK дат не срабатывает.
    PERFORM pg_temp.fn_expect_error('T2.2', 'T2.2: отвод с датой рассмотрения раньше даты назначения при действующем назначении',
        format('UPDATE grants.conflict_of_interest SET result = %L, considered_at = DATE %L WHERE expert_id = %s AND application_id = %s',
               'отвод', '2026-02-15', v_e1, v_apps[10]));
    INSERT INTO pg_temp.test_results (description, passed)
    SELECT 'T2.2 доп: запись конфликта не изменилась после ошибки',
           EXISTS (SELECT 1 FROM grants.conflict_of_interest
                   WHERE expert_id = v_e1 AND application_id = v_apps[10]
                     AND result = 'ожидает рассмотрения'
                     AND considered_at IS NULL
                     AND detected_at = DATE '2026-02-01');
    INSERT INTO pg_temp.test_results (description, passed)
    SELECT 'T2.2 доп: назначение осталось действующим после ошибки',
           EXISTS (SELECT 1 FROM grants.assignment WHERE assignment_id = v_as[10] AND cancelled_at IS NULL);

    -- T3.1: оценки отменённого назначения
    PERFORM pg_temp.fn_expect_error('T3.1', 'T3.1a: вставка оценки отменённого назначения',
        format('INSERT INTO grants.score (assignment_id, comp_criterion_id, points) VALUES (%s, %s, %s)', v_as[11], v_cc2, 7));
    PERFORM pg_temp.fn_expect_error('T3.1', 'T3.1b: изменение оценки отменённого назначения',
        format('UPDATE grants.score SET points = %s WHERE assignment_id = %s AND comp_criterion_id = %s', 8, v_as[12], v_cc1));
    PERFORM pg_temp.fn_expect_error('T3.1', 'T3.1c: удаление оценки отменённого назначения',
        format('DELETE FROM grants.score WHERE assignment_id = %s AND comp_criterion_id = %s', v_as[13], v_cc1));

    -- T3.3: критерий из другого конкурса
    PERFORM pg_temp.fn_expect_error('T3.3', 'T3.3: вставка оценки по критерию другого конкурса',
        format('INSERT INTO grants.score (assignment_id, comp_criterion_id, points) VALUES (%s, %s, %s)', v_as[17], v_cc3, 5));

    -- T3.4: неизменность ключей оценки, приоритет над T3.1 и внешним ключом
    PERFORM pg_temp.fn_expect_error('T3.4', 'T3.4a: смена assignment_id у оценки',
        format('UPDATE grants.score SET assignment_id = %s WHERE assignment_id = %s AND comp_criterion_id = %s', v_as[19], v_as[18], v_cc1));
    PERFORM pg_temp.fn_expect_error('T3.4', 'T3.4b: смена comp_criterion_id у оценки',
        format('UPDATE grants.score SET comp_criterion_id = %s WHERE assignment_id = %s AND comp_criterion_id = %s', v_cc2, v_as[20], v_cc1));
    PERFORM pg_temp.fn_expect_error('T3.4', 'T3.4c: смена assignment_id на отменённое назначение, приоритет T3.4 над T3.1',
        format('UPDATE grants.score SET assignment_id = %s WHERE assignment_id = %s AND comp_criterion_id = %s', v_as[22], v_as[21], v_cc1));
    PERFORM pg_temp.fn_expect_error('T3.4', 'T3.4d: смена assignment_id на несуществующее назначение, приоритет T3.4 над внешним ключом',
        format('UPDATE grants.score SET assignment_id = %s WHERE assignment_id = %s AND comp_criterion_id = %s', 999999999, v_as[23], v_cc1));

    -- T3.2: оценки назначения с заключением.
    -- Для вставки используется критерий другого конкурса: T3.2 срабатывает раньше T3.3.
    PERFORM pg_temp.fn_expect_error('T3.2', 'T3.2a: вставка оценки после заключения, приоритет T3.2 над T3.3',
        format('INSERT INTO grants.score (assignment_id, comp_criterion_id, points) VALUES (%s, %s, %s)', v_as[14], v_cc3, 5));
    PERFORM pg_temp.fn_expect_error('T3.2', 'T3.2b: изменение оценки после заключения',
        format('UPDATE grants.score SET points = %s WHERE assignment_id = %s AND comp_criterion_id = %s', 9, v_as[15], v_cc1));
    PERFORM pg_temp.fn_expect_error('T3.2', 'T3.2c: удаление оценки после заключения',
        format('DELETE FROM grants.score WHERE assignment_id = %s AND comp_criterion_id = %s', v_as[16], v_cc1));

    -- T4.1 и T4.7: удаление заключения и смена назначения у заключения
    PERFORM pg_temp.fn_expect_error('T4.1', 'T4.1: удаление заключения',
        format('DELETE FROM grants.conclusion WHERE assignment_id = %s', v_as[24]));
    PERFORM pg_temp.fn_expect_error('T4.7', 'T4.7: смена assignment_id у заключения',
        format('UPDATE grants.conclusion SET assignment_id = %s WHERE assignment_id = %s', v_as[32], v_as[31]));

    -- T4.2: заключение отменённого назначения
    PERFORM pg_temp.fn_expect_error('T4.2', 'T4.2a: вставка заключения отменённого назначения',
        format('INSERT INTO grants.conclusion (assignment_id, body, recommendation, concluded_at) VALUES (%s, %L, %L, DATE %L)',
               v_as[25], 'TEST-Заключение 25', 'рекомендовать', '2026-03-20'));
    PERFORM pg_temp.fn_expect_error('T4.2', 'T4.2b: изменение заключения отменённого назначения',
        format('UPDATE grants.conclusion SET body = %L WHERE assignment_id = %s', 'TEST-Новый текст 26', v_as[26]));

    -- T4.3: дата заключения раньше даты назначения
    PERFORM pg_temp.fn_expect_error('T4.3', 'T4.3: дата заключения раньше даты назначения',
        format('INSERT INTO grants.conclusion (assignment_id, body, recommendation, concluded_at) VALUES (%s, %L, %L, DATE %L)',
               v_as[27], 'TEST-Заключение 27', 'рекомендовать', '2026-02-20'));

    -- T4.4: заключение при блокирующем конфликте
    PERFORM pg_temp.fn_expect_error('T4.4', 'T4.4: заключение при конфликте ожидает рассмотрения',
        format('INSERT INTO grants.conclusion (assignment_id, body, recommendation, concluded_at) VALUES (%s, %L, %L, DATE %L)',
               v_as[28], 'TEST-Заключение 28', 'рекомендовать', '2026-03-20'));

    -- T4.5: неполный набор оценок
    PERFORM pg_temp.fn_expect_error('T4.5', 'T4.5: заключение при неполном наборе оценок',
        format('INSERT INTO grants.conclusion (assignment_id, body, recommendation, concluded_at) VALUES (%s, %L, %L, DATE %L)',
               v_as[29], 'TEST-Заключение 29', 'рекомендовать', '2026-03-20'));

    -- T4.6: сумма весов конкурса 80
    PERFORM pg_temp.fn_expect_error('T4.6', 'T4.6: заключение при сумме весов конкурса 80',
        format('INSERT INTO grants.conclusion (assignment_id, body, recommendation, concluded_at) VALUES (%s, %L, %L, DATE %L)',
               v_as[30], 'TEST-Заключение 30', 'рекомендовать', '2026-03-20'));

    -- T5.1: неизменность ключей критерия конкурса
    PERFORM pg_temp.fn_expect_error('T5.1', 'T5.1a: смена competition_id у критерия конкурса',
        format('UPDATE grants.competition_criterion SET competition_id = %s WHERE comp_criterion_id = %s', v_c2, v_cc1));
    PERFORM pg_temp.fn_expect_error('T5.1', 'T5.1b: смена criterion_id у критерия конкурса',
        format('UPDATE grants.competition_criterion SET criterion_id = %s WHERE comp_criterion_id = %s', v_k3, v_cc1));

    -- T5.2: конкурс C1, по которому есть заключения действующих назначений
    PERFORM pg_temp.fn_expect_error('T5.2', 'T5.2a: вставка критерия конкурса с заключениями',
        format('INSERT INTO grants.competition_criterion (competition_id, criterion_id, weight) VALUES (%s, %s, %s)', v_c1, v_k3, 10));
    PERFORM pg_temp.fn_expect_error('T5.2', 'T5.2b: изменение weight конкурса с заключениями',
        format('UPDATE grants.competition_criterion SET weight = %s WHERE comp_criterion_id = %s', 50, v_cc1));
    PERFORM pg_temp.fn_expect_error('T5.2', 'T5.2c: удаление критерия конкурса с заключениями',
        format('DELETE FROM grants.competition_criterion WHERE comp_criterion_id = %s', v_cc2));

    -- T5.2: конкурс C2, где заключение принадлежит назначению, которое затем отменили
    PERFORM pg_temp.fn_expect_error('T5.2', 'T5.2d: вставка критерия конкурса, где заключение у отменённого назначения',
        format('INSERT INTO grants.competition_criterion (competition_id, criterion_id, weight) VALUES (%s, %s, %s)', v_c2, v_k1, 10));
    PERFORM pg_temp.fn_expect_error('T5.2', 'T5.2e: изменение weight конкурса, где заключение у отменённого назначения',
        format('UPDATE grants.competition_criterion SET weight = %s WHERE comp_criterion_id = %s', 90, v_cc3));
    PERFORM pg_temp.fn_expect_error('T5.2', 'T5.2f: удаление критерия конкурса, где заключение у отменённого назначения',
        format('DELETE FROM grants.competition_criterion WHERE comp_criterion_id = %s', v_cc3));

    -- T6.1: смена конкурса у заявки с назначениями
    PERFORM pg_temp.fn_expect_error('T6.1', 'T6.1a: смена конкурса у заявки с действующим назначением',
        format('UPDATE grants.grant_application SET competition_id = %s WHERE application_id = %s', v_c2, v_apps[34]));
    PERFORM pg_temp.fn_expect_error('T6.1', 'T6.1b: смена конкурса у заявки с отменённым назначением',
        format('UPDATE grants.grant_application SET competition_id = %s WHERE application_id = %s', v_c2, v_apps[35]));

    -- S8: смена конкурса у заявки без назначений
    PERFORM pg_temp.fn_expect_ok('S8: смена конкурса у заявки без назначений',
        format('UPDATE grants.grant_application SET competition_id = %s WHERE application_id = %s', v_c3, v_apps[44]));

    -- S7: изменение weight до первого заключения в конкурсе C3
    PERFORM pg_temp.fn_expect_ok('S7: изменение weight до первого заключения',
        format('UPDATE grants.competition_criterion SET weight = %s WHERE comp_criterion_id = %s', 60, v_cc4));

    -- S2: создание назначения при конфликте допущено с декларацией
    PERFORM pg_temp.fn_expect_ok('S2: создание назначения при конфликте допущено с декларацией',
        format('INSERT INTO grants.assignment (expert_id, application_id, type, assigned_at) VALUES (%s, %s, %L, DATE %L)',
               v_e1, v_apps[37], 'основная', '2026-03-01'));
    v_aid := NULL;
    SELECT assignment_id INTO v_aid FROM grants.assignment WHERE application_id = v_apps[37];
    v_as[37] := v_aid;

    -- S5a: заключение при полном наборе оценок и сумме весов 100
    PERFORM pg_temp.fn_expect_ok('S5a: заключение при полном наборе оценок и сумме весов 100',
        format('INSERT INTO grants.conclusion (assignment_id, body, recommendation, concluded_at) VALUES (%s, %L, %L, DATE %L)',
               v_as[41], 'TEST-Заключение 41', 'рекомендовать', '2026-03-20'));

    -- S5b: заключение при конфликте допущено с декларацией
    PERFORM pg_temp.fn_expect_ok('S5b: заключение при конфликте допущено с декларацией',
        format('INSERT INTO grants.conclusion (assignment_id, body, recommendation, concluded_at) VALUES (%s, %L, %L, DATE %L)',
               v_as[42], 'TEST-Заключение 42', 'рекомендовать', '2026-03-20'));

    -- S6: изменение текста и рекомендации заключения действующего назначения
    PERFORM pg_temp.fn_expect_ok('S6: изменение текста заключения действующего назначения',
        format('UPDATE grants.conclusion SET body = %L, recommendation = %L WHERE assignment_id = %s',
               'TEST-Обновлённый текст заключения 43', 'рекомендовать с доработкой', v_as[43]));

    -- S3: отвод с датой рассмотрения не раньше даты назначения отменяет действующее назначение
    PERFORM pg_temp.fn_expect_ok('S3: отвод с датой рассмотрения не раньше даты назначения',
        format('INSERT INTO grants.conflict_of_interest (expert_id, application_id, result, detected_at, considered_at) VALUES (%s, %s, %L, DATE %L, DATE %L)',
               v_e1, v_apps[38], 'отвод', '2026-03-05', '2026-03-10'));
    INSERT INTO grants.conflict_basis (conflict_id, basis_type_id)
    SELECT conflict_id, v_bt FROM grants.conflict_of_interest WHERE expert_id = v_e1 AND application_id = v_apps[38];
    INSERT INTO pg_temp.test_results (description, passed)
    SELECT 'S3 доп: cancelled_at назначения равен considered_at конфликта',
           EXISTS (SELECT 1 FROM grants.assignment a
                   JOIN grants.conflict_of_interest c
                     ON c.expert_id = a.expert_id AND c.application_id = a.application_id
                   WHERE a.assignment_id = v_as[38] AND a.cancelled_at = c.considered_at);

    -- S4: изменение и удаление оценки до заключения
    PERFORM pg_temp.fn_expect_ok('S4a: изменение оценки до заключения',
        format('UPDATE grants.score SET points = %s, comment_text = %L WHERE assignment_id = %s AND comp_criterion_id = %s',
               8, 'TEST-Обновлённый комментарий 39', v_as[39], v_cc1));
    PERFORM pg_temp.fn_expect_ok('S4b: удаление оценки до заключения',
        format('DELETE FROM grants.score WHERE assignment_id = %s AND comp_criterion_id = %s', v_as[40], v_cc1));

    -- V1: v_active_assignment не содержит отменённых назначений
    INSERT INTO pg_temp.test_results (description, passed)
    SELECT 'V1: v_active_assignment не содержит отменённых назначений',
           NOT EXISTS (SELECT 1 FROM grants.v_active_assignment v
                       JOIN grants.assignment a ON a.assignment_id = v.assignment_id
                       WHERE a.cancelled_at IS NOT NULL);

    -- V2: v_completed_expertise содержит дополнительную экспертизу с заключением
    INSERT INTO pg_temp.test_results (description, passed)
    SELECT 'V2: v_completed_expertise содержит назначение типа дополнительная с заключением',
           EXISTS (SELECT 1 FROM grants.v_completed_expertise WHERE assignment_id = v_as[45] AND type = 'дополнительная');

    -- V3: v_completed_expertise не содержит отменённое назначение с заключением
    INSERT INTO pg_temp.test_results (description, passed)
    SELECT 'V3: v_completed_expertise не содержит отменённое назначение с заключением',
           NOT EXISTS (SELECT 1 FROM grants.v_completed_expertise WHERE assignment_id = v_as[26]);

    -- V4: v_completed_expertise не содержит действующее назначение без заключения
    INSERT INTO pg_temp.test_results (description, passed)
    SELECT 'V4: v_completed_expertise не содержит действующее назначение без заключения',
           NOT EXISTS (SELECT 1 FROM grants.v_completed_expertise WHERE assignment_id = v_as[17]);

    -- V5: в представлении только действующие назначения с заключением
    INSERT INTO pg_temp.test_results (description, passed)
    SELECT 'V5: v_completed_expertise содержит только действующие назначения с заключением',
           NOT EXISTS (SELECT 1 FROM grants.v_completed_expertise v
                       LEFT JOIN grants.conclusion con ON con.assignment_id = v.assignment_id
                       LEFT JOIN grants.assignment a ON a.assignment_id = v.assignment_id
                       WHERE con.assignment_id IS NULL OR a.cancelled_at IS NOT NULL);

    -- V6: ровно 7 столбцов в порядке раздела 8.2
    INSERT INTO pg_temp.test_results (description, passed)
    SELECT 'V6: v_completed_expertise ровно 7 столбцов в порядке 8.2',
           COALESCE((SELECT array_agg(column_name::text ORDER BY ordinal_position)
                     FROM information_schema.columns
                     WHERE table_schema = 'grants' AND table_name = 'v_completed_expertise'), '{}'::text[])
           = ARRAY['assignment_id','expert_id','application_id','type','assigned_at','concluded_at','recommendation'];
END
$tests$;

-- Итоговая таблица результатов
SELECT test_id, description, passed
FROM pg_temp.test_results
ORDER BY test_id;

-- Строка с числом FAIL: ожидается 0
SELECT COUNT(*) FILTER (WHERE passed = false) AS fail_count,
       COUNT(*) AS total_tests
FROM pg_temp.test_results;

ROLLBACK;
-- КОНЕЦ ФАЙЛА: 07_rule_tests.sql