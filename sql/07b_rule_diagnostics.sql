
-- Версия 1.0, диагностическая проверка K1-K4
-- Все изменения временные. В конце выполняется ROLLBACK.

SET search_path TO grants;

BEGIN;

\echo 'D1: K1 - временное удаление единственного основания конфликта.'

DO $$
DECLARE
    v_conflict_id integer;
    v_basis_type_id integer;
BEGIN
    SELECT cb.conflict_id, cb.basis_type_id
    INTO v_conflict_id, v_basis_type_id
    FROM grants.conflict_basis cb
    GROUP BY cb.conflict_id, cb.basis_type_id
    HAVING COUNT(*) = 1
       AND (
           SELECT COUNT(*)
           FROM grants.conflict_basis x
           WHERE x.conflict_id = cb.conflict_id
       ) = 1
    ORDER BY cb.conflict_id
    LIMIT 1;

    IF v_conflict_id IS NULL THEN
        RAISE EXCEPTION 'D1 FAIL: не найден конфликт с единственным основанием';
    END IF;

    DELETE FROM grants.conflict_basis
    WHERE conflict_id = v_conflict_id
      AND basis_type_id = v_basis_type_id;

    RAISE NOTICE 'D1 OK: основание временно удалено, conflict_id=%', v_conflict_id;
END;
$$;

\echo 'K1: ожидается одна строка.'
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


\echo 'D2: K2a - попытка создать действующее назначение при отводе.'

DO $$
DECLARE
    v_expert_id integer;
    v_application_id integer;
    v_blocked boolean := false;
    v_message text;
BEGIN
    SELECT c.expert_id, c.application_id
    INTO v_expert_id, v_application_id
    FROM grants.conflict_of_interest c
    WHERE c.result = 'отвод'
      AND NOT EXISTS (
          SELECT 1
          FROM grants.assignment a
          WHERE a.expert_id = c.expert_id
            AND a.application_id = c.application_id
      )
    ORDER BY c.conflict_id
    LIMIT 1;

    IF v_expert_id IS NULL THEN
        RAISE EXCEPTION 'D2 FAIL: не найдена пара с отводом без назначения';
    END IF;

    BEGIN
        INSERT INTO grants.assignment (
            expert_id,
            application_id,
            type,
            assigned_at
        )
        VALUES (
            v_expert_id,
            v_application_id,
            'основная',
            DATE '2026-12-10'
        );

    EXCEPTION WHEN raise_exception THEN
        GET STACKED DIAGNOSTICS v_message = MESSAGE_TEXT;

        IF v_message LIKE '[T1.2]%' THEN
            v_blocked := true;
        ELSE
            RAISE;
        END IF;
    END;

    IF NOT v_blocked THEN
        RAISE EXCEPTION 'D2 FAIL: триггер не заблокировал назначение при отводе';
    END IF;

    RAISE NOTICE 'D2 OK: T1.2 заблокировал запрещённое назначение';
END;
$$;

\echo 'K2a: ожидается ноль строк.'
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


\echo 'D3: K3 - временный конкурс без критериев, проверка COALESCE.'

DO $$
DECLARE
    v_competition_id integer;
BEGIN
    INSERT INTO grants.competition (
        name,
        period_start,
        period_end
    )
    VALUES (
        'DIAG-07B-CONFLICT-FREE-COMPETITION',
        DATE '2026-12-10',
        DATE '2026-12-31'
    )
    RETURNING competition_id INTO v_competition_id;

    RAISE NOTICE 'D3 OK: создан временный конкурс без критериев, competition_id=%',
        v_competition_id;
END;
$$;

\echo 'K3: ожидается одна строка с weight_sum = 0.'
SELECT comp.competition_id,
       comp.name,
       COALESCE(SUM(cc.weight), 0) AS weight_sum
FROM grants.competition comp
LEFT JOIN grants.competition_criterion cc
    ON cc.competition_id = comp.competition_id
WHERE comp.name = 'DIAG-07B-CONFLICT-FREE-COMPETITION'
GROUP BY comp.competition_id, comp.name
HAVING COALESCE(SUM(cc.weight), 0) <> 100;


\echo 'D4: K4 - попытка добавить заключение с неполным набором оценок.'

DO $$
DECLARE
    v_assignment_id integer;
    v_assigned_at date;
    v_blocked boolean := false;
    v_message text;
BEGIN
    SELECT a.assignment_id, a.assigned_at
    INTO v_assignment_id, v_assigned_at
    FROM grants.assignment a
    JOIN grants.grant_application ga
        ON ga.application_id = a.application_id
    WHERE a.cancelled_at IS NULL
      AND NOT EXISTS (
          SELECT 1
          FROM grants.conclusion con
          WHERE con.assignment_id = a.assignment_id
      )
      AND EXISTS (
          SELECT 1
          FROM grants.competition_criterion cc
          WHERE cc.competition_id = ga.competition_id
            AND NOT EXISTS (
                SELECT 1
                FROM grants.score s
                WHERE s.assignment_id = a.assignment_id
                  AND s.comp_criterion_id = cc.comp_criterion_id
            )
      )
      AND NOT EXISTS (
          SELECT 1
          FROM grants.conflict_of_interest c
          WHERE c.expert_id = a.expert_id
            AND c.application_id = a.application_id
            AND c.result IN ('ожидает рассмотрения', 'отвод')
      )
    ORDER BY a.assignment_id
    LIMIT 1;

    IF v_assignment_id IS NULL THEN
        RAISE EXCEPTION 'D4 FAIL: не найдено действующее назначение с неполными оценками';
    END IF;

    BEGIN
        INSERT INTO grants.conclusion (
            assignment_id,
            body,
            recommendation,
            concluded_at
        )
        VALUES (
            v_assignment_id,
            'Временное диагностическое заключение.',
            'рекомендовать',
            GREATEST(v_assigned_at, DATE '2026-12-10')
        );

    EXCEPTION WHEN raise_exception THEN
        GET STACKED DIAGNOSTICS v_message = MESSAGE_TEXT;

        IF v_message LIKE '[T4.5]%' THEN
            v_blocked := true;
        ELSE
            RAISE;
        END IF;
    END;

    IF NOT v_blocked THEN
        RAISE EXCEPTION 'D4 FAIL: T4.5 не заблокировал заключение с неполными оценками';
    END IF;

    RAISE NOTICE 'D4 OK: T4.5 заблокировал заключение, assignment_id=%',
        v_assignment_id;
END;
$$;

\echo 'K4: ожидается ноль строк.'
SELECT con.assignment_id,
       COUNT(*) AS missing_criteria_count
FROM grants.conclusion con
JOIN grants.assignment a
    ON a.assignment_id = con.assignment_id
JOIN grants.grant_application ga
    ON ga.application_id = a.application_id
JOIN grants.competition_criterion cc
    ON cc.competition_id = ga.competition_id
WHERE NOT EXISTS (
    SELECT 1
    FROM grants.score s
    WHERE s.assignment_id = con.assignment_id
      AND s.comp_criterion_id = cc.comp_criterion_id
)
GROUP BY con.assignment_id
ORDER BY con.assignment_id;

\echo 'D5: COALESCE - проверка T4.6 на конкурсе без критериев.'

DO $$
DECLARE
    v_competition_id integer;
    v_application_id integer;
    v_assignment_id integer;
    v_direction_id integer;
    v_expert_id integer;
    v_blocked boolean := false;
    v_message text;
BEGIN
    SELECT competition_id
    INTO v_competition_id
    FROM grants.competition
    WHERE name = 'DIAG-07B-CONFLICT-FREE-COMPETITION';

    SELECT direction_id
    INTO v_direction_id
    FROM grants.direction
    ORDER BY direction_id
    LIMIT 1;

    SELECT expert_id
    INTO v_expert_id
    FROM grants.expert
    ORDER BY expert_id
    LIMIT 1;

    INSERT INTO grants.grant_application (
        reg_number,
        title,
        applicant_org,
        competition_id,
        direction_id
    )
    VALUES (
        'DIAG-07B-001',
        'Временная заявка для проверки конкурса без критериев',
        'Диагностическая организация',
        v_competition_id,
        v_direction_id
    )
    RETURNING application_id INTO v_application_id;

    INSERT INTO grants.assignment (
        expert_id,
        application_id,
        type,
        assigned_at
    )
    VALUES (
        v_expert_id,
        v_application_id,
        'основная',
        DATE '2026-12-10'
    )
    RETURNING assignment_id INTO v_assignment_id;

    BEGIN
        INSERT INTO grants.conclusion (
            assignment_id,
            body,
            recommendation,
            concluded_at
        )
        VALUES (
            v_assignment_id,
            'Временное заключение для проверки суммы весов.',
            'рекомендовать',
            DATE '2026-12-10'
        );

    EXCEPTION WHEN raise_exception THEN
        GET STACKED DIAGNOSTICS v_message = MESSAGE_TEXT;

        IF v_message LIKE '[T4.6]%' THEN
            v_blocked := true;
        ELSE
            RAISE;
        END IF;
    END;

    IF NOT v_blocked THEN
        RAISE EXCEPTION 'D5 FAIL: T4.6 не заблокировал заключение при сумме весов 0';
    END IF;

    RAISE NOTICE 'D5 OK: T4.6 заблокировал заключение при сумме весов 0';
END;
$$;

\echo 'Итог: все диагностические операции завершены. Далее выполняется ROLLBACK.'
ROLLBACK;

\echo 'КОНЕЦ ФАЙЛА: 07b_rule_diagnostics.sql'
