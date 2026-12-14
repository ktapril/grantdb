-- Версия 1.0, этап 2
SET search_path TO grants;

BEGIN;

-- Повторный запуск без 00: сначала снимаем представления (зависимое раньше базового)
DROP VIEW IF EXISTS grants.v_completed_expertise;
DROP VIEW IF EXISTS grants.v_active_assignment;

-- Снимаем все семь триггеров
DROP TRIGGER IF EXISTS trg_assignment_guard ON grants.assignment;
DROP TRIGGER IF EXISTS trg_conflict_immutable ON grants.conflict_of_interest;
DROP TRIGGER IF EXISTS trg_conflict_rejection ON grants.conflict_of_interest;
DROP TRIGGER IF EXISTS trg_score_guard ON grants.score;
DROP TRIGGER IF EXISTS trg_conclusion_guard ON grants.conclusion;
DROP TRIGGER IF EXISTS trg_cc_guard ON grants.competition_criterion;
DROP TRIGGER IF EXISTS trg_application_guard ON grants.grant_application;

-- Т1: охрана назначений
CREATE OR REPLACE FUNCTION grants.fn_assignment_guard() RETURNS trigger
LANGUAGE plpgsql
AS $$
-- Т1: таблица assignment, события INSERT и UPDATE, момент BEFORE, построчно.
-- Правила: T1.1 (неизменность пары эксперт-заявка), T1.2 (запрет при блокирующем конфликте).
BEGIN
    -- Шаг 1 (T1.1): при UPDATE запрещена смена эксперта или заявки
    IF TG_OP = 'UPDATE' THEN
        IF NEW.expert_id IS DISTINCT FROM OLD.expert_id
           OR NEW.application_id IS DISTINCT FROM OLD.application_id THEN
            RAISE EXCEPTION '[T1.1] Смена эксперта или заявки в назначении запрещена: создайте новое назначение (assignment_id=%, expert_id: % -> %, application_id: % -> %)',
                OLD.assignment_id, OLD.expert_id, NEW.expert_id, OLD.application_id, NEW.application_id;
        END IF;
    END IF;

    -- Шаг 2: проверки конфликта только когда назначение становится действующим:
    -- INSERT с пустой датой отмены либо UPDATE со снятием даты отмены.
    -- Правка типа, даты назначения или установка даты отмены конфликт не проверяют.
    IF NOT (
        (TG_OP = 'INSERT' AND NEW.cancelled_at IS NULL)
        OR (TG_OP = 'UPDATE' AND OLD.cancelled_at IS NOT NULL AND NEW.cancelled_at IS NULL)
    ) THEN
        RETURN NEW;
    END IF;

    -- Шаг 3 (T1.2): блокирующий конфликт пары — 'ожидает рассмотрения' или 'отвод'
    IF EXISTS (
        SELECT 1
        FROM grants.conflict_of_interest c
        WHERE c.expert_id = NEW.expert_id
          AND c.application_id = NEW.application_id
          AND c.result IN ('ожидает рассмотрения', 'отвод')
    ) THEN
        RAISE EXCEPTION '[T1.2] Действующее назначение при блокирующем конфликте пары запрещено (expert_id=%, application_id=%)',
            NEW.expert_id, NEW.application_id;
    END IF;

    -- Шаг 4: запись разрешена
    RETURN NEW;
END;
$$;

COMMENT ON FUNCTION grants.fn_assignment_guard() IS
'Т1: охрана назначений. BEFORE INSERT OR UPDATE: T1.1 запрещает смену эксперта или заявки; T1.2 запрещает действие назначения при блокирующем конфликте пары. Проверка конфликта только при становлении назначения действующим.';

-- Т2а: неизменность пары в конфликте
CREATE OR REPLACE FUNCTION grants.fn_conflict_immutable() RETURNS trigger
LANGUAGE plpgsql
AS $$
-- Т2а: таблица conflict_of_interest, событие UPDATE, момент BEFORE, построчно.
-- Правило: T2.1 (неизменность пары эксперт-заявка).
BEGIN
    -- Шаг 1 (T2.1): пара эксперт-заявка неизменяема
    IF NEW.expert_id IS DISTINCT FROM OLD.expert_id
       OR NEW.application_id IS DISTINCT FROM OLD.application_id THEN
        RAISE EXCEPTION '[T2.1] Смена эксперта или заявки в конфликте запрещена (conflict_id=%, expert_id: % -> %, application_id: % -> %)',
            OLD.conflict_id, OLD.expert_id, NEW.expert_id, OLD.application_id, NEW.application_id;
    END IF;

    -- Шаг 2: запись разрешена
    RETURN NEW;
END;
$$;

COMMENT ON FUNCTION grants.fn_conflict_immutable() IS
'Т2а: BEFORE UPDATE конфликта. T2.1 запрещает смену эксперта или заявки в записи конфликта.';

-- Т2б: отвод отменяет действующее назначение
CREATE OR REPLACE FUNCTION grants.fn_conflict_rejection() RETURNS trigger
LANGUAGE plpgsql
AS $$
-- Т2б: таблица conflict_of_interest, события INSERT и UPDATE, момент AFTER, построчно.
-- Правило: T2.2 (дата рассмотрения отвода не раньше даты назначения).
DECLARE
    v_assignment_id integer;
    v_assigned_at date;
BEGIN
    -- Шаг 1: реагируем только на результат 'отвод'
    IF NEW.result IS DISTINCT FROM 'отвод' THEN
        RETURN NULL;
    END IF;

    -- Шаг 2: действующее назначение пары; из-за UNIQUE пары строка не более одной
    SELECT a.assignment_id, a.assigned_at
    INTO v_assignment_id, v_assigned_at
    FROM grants.assignment a
    WHERE a.expert_id = NEW.expert_id
      AND a.application_id = NEW.application_id
      AND a.cancelled_at IS NULL;

    IF NOT FOUND THEN
        RETURN NULL;
    END IF;

    -- Шаг 3 (T2.2): дата рассмотрения не раньше даты назначения;
    -- ошибка отменяет весь оператор, включая вставку или изменение конфликта.
    -- При результате 'отвод' considered_at не пусто по CHECK схемы; пустота проверяется через IS NOT NULL.
    IF NEW.considered_at IS NOT NULL AND NEW.considered_at < v_assigned_at THEN
        RAISE EXCEPTION '[T2.2] Дата рассмотрения отвода раньше даты назначения (conflict_id=%, assignment_id=%, considered_at=%, assigned_at=%)',
            NEW.conflict_id, v_assignment_id, NEW.considered_at, v_assigned_at;
    END IF;

    -- Шаг 4: отменяем назначение датой рассмотрения, один UPDATE по assignment_id
    UPDATE grants.assignment
    SET cancelled_at = NEW.considered_at
    WHERE assignment_id = v_assignment_id;

    -- Шаг 5: для AFTER-триггера возвращаем NULL
    RETURN NULL;
END;
$$;

COMMENT ON FUNCTION grants.fn_conflict_rejection() IS
'Т2б: AFTER INSERT OR UPDATE конфликта. При результате ''отвод'' находит действующее назначение пары, проверяет T2.2 (дата рассмотрения не раньше даты назначения) и отменяет назначение датой рассмотрения.';

-- Т3: охрана оценок
CREATE OR REPLACE FUNCTION grants.fn_score_guard() RETURNS trigger
LANGUAGE plpgsql
AS $$
-- Т3: таблица score, события INSERT, UPDATE, DELETE, момент BEFORE, построчно.
-- Правила: T3.4 (неизменность ключей), T3.1 (отменённое назначение),
-- T3.2 (назначение с заключением), T3.3 (критерий из конкурса назначения, только INSERT).
DECLARE
    v_assignment_id integer;
    v_comp_criterion_id integer;
    v_cancelled_at date;
    v_assignment_competition_id integer;
    v_criterion_competition_id integer;
BEGIN
    -- Шаг 1 (T3.4): при UPDATE ключи оценки неизменяемы.
    -- Проверка выполняется до поиска назначения: смена ключей запрещена независимо от того,
    -- существует ли новое назначение и отменено ли оно.
    IF TG_OP = 'UPDATE' THEN
        IF NEW.assignment_id IS DISTINCT FROM OLD.assignment_id
           OR NEW.comp_criterion_id IS DISTINCT FROM OLD.comp_criterion_id THEN
            RAISE EXCEPTION '[T3.4] Смена назначения или критерия в оценке запрещена (assignment_id: % -> %, comp_criterion_id: % -> %)',
                OLD.assignment_id, NEW.assignment_id, OLD.comp_criterion_id, NEW.comp_criterion_id;
        END IF;
    END IF;

    -- Шаг 2: идентификаторы берём из OLD для DELETE, иначе из NEW
    IF TG_OP = 'DELETE' THEN
        v_assignment_id := OLD.assignment_id;
        v_comp_criterion_id := OLD.comp_criterion_id;
    ELSE
        v_assignment_id := NEW.assignment_id;
        v_comp_criterion_id := NEW.comp_criterion_id;
    END IF;

    -- Шаг 3: если назначение не найдено, нарушение внешнего ключа сообщит сама СУБД (п. 4.8)
    SELECT a.cancelled_at INTO v_cancelled_at
    FROM grants.assignment a
    WHERE a.assignment_id = v_assignment_id;

    IF NOT FOUND THEN
        IF TG_OP = 'DELETE' THEN
            RETURN OLD;
        ELSE
            RETURN NEW;
        END IF;
    END IF;

    -- Шаг 4 (T3.1): отменённое назначение — запрет для INSERT, UPDATE и DELETE
    IF v_cancelled_at IS NOT NULL THEN
        RAISE EXCEPTION '[T3.1] Операции с оценками отменённого назначения запрещены (assignment_id=%, comp_criterion_id=%)',
            v_assignment_id, v_comp_criterion_id;
    END IF;

    -- Шаг 5 (T3.2): назначение с заключением — запрет для INSERT, UPDATE и DELETE
    IF EXISTS (
        SELECT 1
        FROM grants.conclusion con
        WHERE con.assignment_id = v_assignment_id
    ) THEN
        RAISE EXCEPTION '[T3.2] Операции с оценками назначения, имеющего заключение, запрещены (assignment_id=%, comp_criterion_id=%)',
            v_assignment_id, v_comp_criterion_id;
    END IF;

    -- Шаг 6 (T3.3): только при INSERT критерий должен относиться к конкурсу назначения;
    -- при UPDATE и DELETE проверка не выполняется, ключи оценки неизменяемы
    IF TG_OP = 'INSERT' THEN
        -- Конкурс назначения: assignment, затем grant_application (п. 6.3)
        SELECT ga.competition_id INTO v_assignment_competition_id
        FROM grants.assignment a
        JOIN grants.grant_application ga ON ga.application_id = a.application_id
        WHERE a.assignment_id = v_assignment_id;

        SELECT cc.competition_id INTO v_criterion_competition_id
        FROM grants.competition_criterion cc
        WHERE cc.comp_criterion_id = NEW.comp_criterion_id;

        -- Если строка критерия конкурса не найдена, нарушение внешнего ключа сообщит СУБД (п. 4.8)
        IF NOT FOUND THEN
            RETURN NEW;
        END IF;

        IF v_criterion_competition_id IS DISTINCT FROM v_assignment_competition_id THEN
            RAISE EXCEPTION '[T3.3] Критерий не относится к конкурсу назначения (assignment_id=%, comp_criterion_id=%, конкурс критерия=%, конкурс назначения=%)',
                v_assignment_id, NEW.comp_criterion_id, v_criterion_competition_id, v_assignment_competition_id;
        END IF;
    END IF;

    -- Возврат: для DELETE OLD, иначе NEW.
    -- Разрешено: до заключения менять points и comment_text и удалять оценки действующего назначения.
    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    ELSE
        RETURN NEW;
    END IF;
END;
$$;

COMMENT ON FUNCTION grants.fn_score_guard() IS
'Т3: охрана оценок. BEFORE INSERT OR UPDATE OR DELETE: T3.4 неизменность ключей, T3.1 запрет при отменённом назначении, T3.2 запрет при наличии заключения, T3.3 (только INSERT) критерий из конкурса назначения. Если назначение или критерий не найдены, ошибку внешнего ключа сообщает СУБД.';

-- Т4: охрана заключений
CREATE OR REPLACE FUNCTION grants.fn_conclusion_guard() RETURNS trigger
LANGUAGE plpgsql
AS $$
-- Т4: таблица conclusion, события INSERT, UPDATE, DELETE, момент BEFORE, построчно.
-- Правила: T4.1 (запрет DELETE), T4.7 (неизменность назначения), T4.2 (отменённое назначение),
-- T4.3 (дата заключения), T4.4 (блокирующий конфликт), T4.5 (полнота оценок), T4.6 (сумма весов 100).
DECLARE
    v_cancelled_at date;
    v_assigned_at date;
    v_expert_id integer;
    v_application_id integer;
    v_competition_id integer;
    v_missing_count integer;
    v_weight_sum numeric;
BEGIN
    -- Шаг 1 (T4.1): удаление заключения запрещено всегда
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION '[T4.1] Удаление заключения запрещено (assignment_id=%)', OLD.assignment_id;
    END IF;

    -- Шаг 2 (T4.7): при UPDATE смена назначения запрещена
    IF TG_OP = 'UPDATE' THEN
        IF NEW.assignment_id IS DISTINCT FROM OLD.assignment_id THEN
            RAISE EXCEPTION '[T4.7] Смена назначения у заключения запрещена (assignment_id: % -> %)',
                OLD.assignment_id, NEW.assignment_id;
        END IF;
    END IF;

    -- Шаг 3: назначение по NEW.assignment_id; если не найдено, ошибку внешнего ключа сообщит СУБД (п. 4.8)
    SELECT a.cancelled_at, a.assigned_at, a.expert_id, a.application_id
    INTO v_cancelled_at, v_assigned_at, v_expert_id, v_application_id
    FROM grants.assignment a
    WHERE a.assignment_id = NEW.assignment_id;

    IF NOT FOUND THEN
        RETURN NEW;
    END IF;

    -- Шаг 4 (T4.2, T4.3): для INSERT и UPDATE
    IF v_cancelled_at IS NOT NULL THEN
        RAISE EXCEPTION '[T4.2] Заключение по отменённому назначению запрещено (assignment_id=%)', NEW.assignment_id;
    END IF;

    IF NEW.concluded_at < v_assigned_at THEN
        RAISE EXCEPTION '[T4.3] Дата заключения раньше даты назначения (assignment_id=%, concluded_at=%, assigned_at=%)',
            NEW.assignment_id, NEW.concluded_at, v_assigned_at;
    END IF;

    -- Шаг 5: только при INSERT, в порядке а, б, в
    IF TG_OP = 'INSERT' THEN
        -- а) T4.4: блокирующий конфликт пары назначения
        IF EXISTS (
            SELECT 1
            FROM grants.conflict_of_interest c
            WHERE c.expert_id = v_expert_id
              AND c.application_id = v_application_id
              AND c.result IN ('ожидает рассмотрения', 'отвод')
        ) THEN
            RAISE EXCEPTION '[T4.4] Заключение при блокирующем конфликте пары запрещено (assignment_id=%, expert_id=%, application_id=%)',
                NEW.assignment_id, v_expert_id, v_application_id;
        END IF;

        -- Конкурс назначения: grant_application заявки назначения (п. 6.3)
        SELECT ga.competition_id INTO v_competition_id
        FROM grants.grant_application ga
        WHERE ga.application_id = v_application_id;

        -- б) T4.5: критерии конкурса без оценки назначения (п. 6.5)
        SELECT COUNT(*) INTO v_missing_count
        FROM grants.competition_criterion cc
        WHERE cc.competition_id = v_competition_id
          AND NOT EXISTS (
              SELECT 1
              FROM grants.score s
              WHERE s.assignment_id = NEW.assignment_id
                AND s.comp_criterion_id = cc.comp_criterion_id
          );

        IF v_missing_count > 0 THEN
            RAISE EXCEPTION '[T4.5] Не все критерии конкурса оценены (assignment_id=%, competition_id=%, критериев без оценки=%)',
                NEW.assignment_id, v_competition_id, v_missing_count;
        END IF;

        -- в) T4.6: сумма весов критериев конкурса равна 100; без критериев сумма 0 (COALESCE)
        SELECT COALESCE(SUM(cc.weight), 0) INTO v_weight_sum
        FROM grants.competition_criterion cc
        WHERE cc.competition_id = v_competition_id;

        IF v_weight_sum IS DISTINCT FROM 100 THEN
            RAISE EXCEPTION '[T4.6] Сумма весов критериев конкурса не равна 100 (assignment_id=%, competition_id=%, сумма весов=%)',
                NEW.assignment_id, v_competition_id, v_weight_sum;
        END IF;
    END IF;

    -- Шаг 6: запись разрешена. Разрешено: UPDATE текста и рекомендации заключения действующего назначения.
    RETURN NEW;
END;
$$;

COMMENT ON FUNCTION grants.fn_conclusion_guard() IS
'Т4: охрана заключений. BEFORE INSERT OR UPDATE OR DELETE: T4.1 запрет удаления, T4.7 неизменность назначения, T4.2 запрет по отменённому назначению, T4.3 дата заключения не раньше даты назначения; только INSERT: T4.4 блокирующий конфликт, T4.5 полнота оценок, T4.6 сумма весов 100 (COALESCE для конкурса без критериев).';

-- Т5: охрана критериев конкурса
CREATE OR REPLACE FUNCTION grants.fn_cc_guard() RETURNS trigger
LANGUAGE plpgsql
AS $$
-- Т5: таблица competition_criterion, события INSERT, UPDATE, DELETE, момент BEFORE, построчно.
-- Правила: T5.1 (неизменность ключей, менять можно только weight), T5.2 (запрет при наличии заключений).
DECLARE
    v_competition_id integer;
    v_comp_criterion_id integer;
BEGIN
    -- Шаг 1 (T5.1): при UPDATE запрещена смена конкурса или критерия
    IF TG_OP = 'UPDATE' THEN
        IF NEW.competition_id IS DISTINCT FROM OLD.competition_id
           OR NEW.criterion_id IS DISTINCT FROM OLD.criterion_id THEN
            RAISE EXCEPTION '[T5.1] Смена конкурса или критерия запрещена: менять можно только вес (comp_criterion_id=%, competition_id: % -> %, criterion_id: % -> %)',
                OLD.comp_criterion_id, OLD.competition_id, NEW.competition_id, OLD.criterion_id, NEW.criterion_id;
        END IF;
    END IF;

    -- Шаг 2: конкурс берём из OLD для DELETE, иначе из NEW
    IF TG_OP = 'DELETE' THEN
        v_competition_id := OLD.competition_id;
        v_comp_criterion_id := OLD.comp_criterion_id;
    ELSE
        v_competition_id := NEW.competition_id;
        v_comp_criterion_id := NEW.comp_criterion_id;
    END IF;

    -- Шаг 3 (T5.2): заключения любых назначений заявок этого конкурса,
    -- в том числе отменённых назначений: условия по cancelled_at здесь нет
    IF EXISTS (
        SELECT 1
        FROM grants.conclusion con
        JOIN grants.assignment a ON a.assignment_id = con.assignment_id
        JOIN grants.grant_application ga ON ga.application_id = a.application_id
        WHERE ga.competition_id = v_competition_id
    ) THEN
        RAISE EXCEPTION '[T5.2] Изменение критериев конкурса, по которому есть заключения, запрещено (comp_criterion_id=%, competition_id=%)',
            v_comp_criterion_id, v_competition_id;
    END IF;

    -- Шаг 4: для DELETE OLD, иначе NEW
    IF TG_OP = 'DELETE' THEN
        RETURN OLD;
    ELSE
        RETURN NEW;
    END IF;
END;
$$;

COMMENT ON FUNCTION grants.fn_cc_guard() IS
'Т5: охрана критериев конкурса. BEFORE INSERT OR UPDATE OR DELETE: T5.1 неизменность конкурса и критерия (менять можно только вес), T5.2 запрет любых изменений, если по конкурсу есть заключения, включая заключения отменённых назначений.';

-- Т6: охрана конкурса заявки
CREATE OR REPLACE FUNCTION grants.fn_application_guard() RETURNS trigger
LANGUAGE plpgsql
AS $$
-- Т6: таблица grant_application, событие UPDATE OF competition_id, момент BEFORE, построчно.
-- Правило: T6.1 (запрет смены конкурса при наличии назначений, в том числе отменённых).
BEGIN
    -- Если конкурс реально изменился и у заявки есть хотя бы одно назначение, запрет
    IF NEW.competition_id IS DISTINCT FROM OLD.competition_id THEN
        IF EXISTS (
            SELECT 1
            FROM grants.assignment a
            WHERE a.application_id = NEW.application_id
        ) THEN
            RAISE EXCEPTION '[T6.1] Смена конкурса у заявки с назначениями запрещена (application_id=%, competition_id: % -> %)',
                NEW.application_id, OLD.competition_id, NEW.competition_id;
        END IF;
    END IF;

    -- Запись разрешена
    RETURN NEW;
END;
$$;

COMMENT ON FUNCTION grants.fn_application_guard() IS
'Т6: BEFORE UPDATE OF competition_id заявки. T6.1 запрещает смену конкурса, если у заявки есть хотя бы одно назначение, в том числе отменённое.';

-- Семь триггеров, все FOR EACH ROW
CREATE TRIGGER trg_assignment_guard
BEFORE INSERT OR UPDATE ON grants.assignment
FOR EACH ROW EXECUTE FUNCTION grants.fn_assignment_guard();

COMMENT ON TRIGGER trg_assignment_guard ON grants.assignment IS
'Т1: BEFORE INSERT OR UPDATE, построчно. Правила T1.1, T1.2: неизменность пары и запрет действующего назначения при блокирующем конфликте.';

CREATE TRIGGER trg_conflict_immutable
BEFORE UPDATE ON grants.conflict_of_interest
FOR EACH ROW EXECUTE FUNCTION grants.fn_conflict_immutable();

COMMENT ON TRIGGER trg_conflict_immutable ON grants.conflict_of_interest IS
'Т2а: BEFORE UPDATE, построчно. Правило T2.1: неизменность пары эксперт-заявка в конфликте.';

CREATE TRIGGER trg_conflict_rejection
AFTER INSERT OR UPDATE ON grants.conflict_of_interest
FOR EACH ROW EXECUTE FUNCTION grants.fn_conflict_rejection();

COMMENT ON TRIGGER trg_conflict_rejection ON grants.conflict_of_interest IS
'Т2б: AFTER INSERT OR UPDATE, построчно. Правило T2.2: отвод отменяет действующее назначение пары датой рассмотрения, если она не раньше даты назначения.';

CREATE TRIGGER trg_score_guard
BEFORE INSERT OR UPDATE OR DELETE ON grants.score
FOR EACH ROW EXECUTE FUNCTION grants.fn_score_guard();

COMMENT ON TRIGGER trg_score_guard ON grants.score IS
'Т3: BEFORE INSERT OR UPDATE OR DELETE, построчно. Правила T3.1, T3.2, T3.3, T3.4: охрана оценок отменённых назначений и назначений с заключением, неизменность ключей, принадлежность критерия конкурсу назначения.';

CREATE TRIGGER trg_conclusion_guard
BEFORE INSERT OR UPDATE OR DELETE ON grants.conclusion
FOR EACH ROW EXECUTE FUNCTION grants.fn_conclusion_guard();

COMMENT ON TRIGGER trg_conclusion_guard ON grants.conclusion IS
'Т4: BEFORE INSERT OR UPDATE OR DELETE, построчно. Правила T4.1-T4.7: охрана заключений, полнота оценок и сумма весов при вставке.';

CREATE TRIGGER trg_cc_guard
BEFORE INSERT OR UPDATE OR DELETE ON grants.competition_criterion
FOR EACH ROW EXECUTE FUNCTION grants.fn_cc_guard();

COMMENT ON TRIGGER trg_cc_guard ON grants.competition_criterion IS
'Т5: BEFORE INSERT OR UPDATE OR DELETE, построчно. Правила T5.1, T5.2: неизменность ключей и запрет изменений при наличии заключений по конкурсу.';

CREATE TRIGGER trg_application_guard
BEFORE UPDATE OF competition_id ON grants.grant_application
FOR EACH ROW EXECUTE FUNCTION grants.fn_application_guard();

COMMENT ON TRIGGER trg_application_guard ON grants.grant_application IS
'Т6: BEFORE UPDATE OF competition_id, построчно. Правило T6.1: запрет смены конкурса заявки при наличии назначений.';

-- Представления: только отбор строк, без вычисляемых столбцов
CREATE VIEW grants.v_active_assignment AS
SELECT a.assignment_id,
       a.expert_id,
       a.application_id,
       a.type,
       a.assigned_at
FROM grants.assignment a
WHERE a.cancelled_at IS NULL;

COMMENT ON VIEW grants.v_active_assignment IS
'Неотменённые назначения: строки assignment с cancelled_at IS NULL. Столбцы: assignment_id, expert_id, application_id, type, assigned_at.';

CREATE VIEW grants.v_completed_expertise AS
SELECT v.assignment_id,
       v.expert_id,
       v.application_id,
       v.type,
       v.assigned_at,
       con.concluded_at,
       con.recommendation
FROM grants.v_active_assignment v
JOIN grants.conclusion con ON con.assignment_id = v.assignment_id;

COMMENT ON VIEW grants.v_completed_expertise IS
'Завершённые экспертизы: действующие назначения, для которых есть заключение. Основные и дополнительные не различаются. Текст заключения (body) не включается. Столбцы: assignment_id, expert_id, application_id, type, assigned_at, concluded_at, recommendation.';

COMMIT;
-- КОНЕЦ ФАЙЛА: 03_triggers_views.sql