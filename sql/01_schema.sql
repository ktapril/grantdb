-- Версия 1.0, этап 1
SET search_path TO grants;

CREATE TABLE direction (
    direction_id integer GENERATED ALWAYS AS IDENTITY,
    name varchar(100) NOT NULL,
    CONSTRAINT pk_direction PRIMARY KEY (direction_id),
    CONSTRAINT uq_direction_name UNIQUE (name)
);
COMMENT ON TABLE direction IS 'Направления грантовых заявок';
COMMENT ON COLUMN direction.direction_id IS 'Идентификатор направления';
COMMENT ON COLUMN direction.name IS 'Название направления';

CREATE TABLE competition (
    competition_id integer GENERATED ALWAYS AS IDENTITY,
    name varchar(200) NOT NULL,
    period_start date NOT NULL,
    period_end date NOT NULL,
    CONSTRAINT pk_competition PRIMARY KEY (competition_id),
    CONSTRAINT uq_competition_name UNIQUE (name),
    CONSTRAINT ck_competition_period CHECK (period_end >= period_start)
);
COMMENT ON TABLE competition IS 'Конкурсы грантов';
COMMENT ON COLUMN competition.competition_id IS 'Идентификатор конкурса';
COMMENT ON COLUMN competition.name IS 'Название конкурса';
COMMENT ON COLUMN competition.period_start IS 'Дата начала периода конкурса';
COMMENT ON COLUMN competition.period_end IS 'Дата окончания периода конкурса';

CREATE TABLE criterion (
    criterion_id integer GENERATED ALWAYS AS IDENTITY,
    name varchar(100) NOT NULL,
    description varchar(500) NOT NULL,
    CONSTRAINT pk_criterion PRIMARY KEY (criterion_id),
    CONSTRAINT uq_criterion_name UNIQUE (name)
);
COMMENT ON TABLE criterion IS 'Критерии оценки заявок';
COMMENT ON COLUMN criterion.criterion_id IS 'Идентификатор критерия';
COMMENT ON COLUMN criterion.name IS 'Название критерия';
COMMENT ON COLUMN criterion.description IS 'Описание критерия';

CREATE TABLE expert (
    expert_id integer GENERATED ALWAYS AS IDENTITY,
    last_name varchar(50) NOT NULL,
    first_name varchar(50) NOT NULL,
    middle_name varchar(50),
    organization varchar(200) NOT NULL,
    email varchar(100) NOT NULL,
    CONSTRAINT pk_expert PRIMARY KEY (expert_id),
    CONSTRAINT uq_expert_email UNIQUE (email)
);
COMMENT ON TABLE expert IS 'Эксперты';
COMMENT ON COLUMN expert.expert_id IS 'Идентификатор эксперта';
COMMENT ON COLUMN expert.last_name IS 'Фамилия эксперта';
COMMENT ON COLUMN expert.first_name IS 'Имя эксперта';
COMMENT ON COLUMN expert.middle_name IS 'Отчество эксперта';
COMMENT ON COLUMN expert.organization IS 'Организация эксперта';
COMMENT ON COLUMN expert.email IS 'Электронная почта эксперта';

CREATE TABLE conflict_basis_type (
    basis_type_id integer GENERATED ALWAYS AS IDENTITY,
    name varchar(150) NOT NULL,
    CONSTRAINT pk_conflict_basis_type PRIMARY KEY (basis_type_id),
    CONSTRAINT uq_conflict_basis_type_name UNIQUE (name)
);
COMMENT ON TABLE conflict_basis_type IS 'Типы оснований конфликта интересов';
COMMENT ON COLUMN conflict_basis_type.basis_type_id IS 'Идентификатор типа основания';
COMMENT ON COLUMN conflict_basis_type.name IS 'Название типа основания';

CREATE TABLE grant_application (
    application_id integer GENERATED ALWAYS AS IDENTITY,
    reg_number varchar(30) NOT NULL,
    title varchar(300) NOT NULL,
    applicant_org varchar(200) NOT NULL,
    competition_id integer NOT NULL,
    direction_id integer NOT NULL,
    CONSTRAINT pk_grant_application PRIMARY KEY (application_id),
    CONSTRAINT uq_grant_application_reg_number UNIQUE (reg_number),
    CONSTRAINT fk_grant_application_competition FOREIGN KEY (competition_id) REFERENCES competition (competition_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_grant_application_direction FOREIGN KEY (direction_id) REFERENCES direction (direction_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);
COMMENT ON TABLE grant_application IS 'Грантовые заявки';
COMMENT ON COLUMN grant_application.application_id IS 'Идентификатор заявки';
COMMENT ON COLUMN grant_application.reg_number IS 'Регистрационный номер заявки';
COMMENT ON COLUMN grant_application.title IS 'Название заявки';
COMMENT ON COLUMN grant_application.applicant_org IS 'Организация-заявитель';
COMMENT ON COLUMN grant_application.competition_id IS 'Идентификатор конкурса';
COMMENT ON COLUMN grant_application.direction_id IS 'Идентификатор направления';

CREATE TABLE competition_criterion (
    comp_criterion_id integer GENERATED ALWAYS AS IDENTITY,
    competition_id integer NOT NULL,
    criterion_id integer NOT NULL,
    weight numeric(5,2) NOT NULL,
    CONSTRAINT pk_competition_criterion PRIMARY KEY (comp_criterion_id),
    CONSTRAINT uq_competition_criterion_pair UNIQUE (competition_id, criterion_id),
    CONSTRAINT fk_competition_criterion_competition FOREIGN KEY (competition_id) REFERENCES competition (competition_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_competition_criterion_criterion FOREIGN KEY (criterion_id) REFERENCES criterion (criterion_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_competition_criterion_weight CHECK (weight > 0 AND weight <= 100)
);
COMMENT ON TABLE competition_criterion IS 'Критерии конкурса';
COMMENT ON COLUMN competition_criterion.comp_criterion_id IS 'Идентификатор критерия конкурса';
COMMENT ON COLUMN competition_criterion.competition_id IS 'Идентификатор конкурса';
COMMENT ON COLUMN competition_criterion.criterion_id IS 'Идентификатор критерия';
COMMENT ON COLUMN competition_criterion.weight IS 'Вес критерия';

CREATE TABLE expert_direction (
    expert_id integer NOT NULL,
    direction_id integer NOT NULL,
    CONSTRAINT pk_expert_direction PRIMARY KEY (expert_id, direction_id),
    CONSTRAINT fk_expert_direction_expert FOREIGN KEY (expert_id) REFERENCES expert (expert_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_expert_direction_direction FOREIGN KEY (direction_id) REFERENCES direction (direction_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);
COMMENT ON TABLE expert_direction IS 'Направления экспертизы эксперта';
COMMENT ON COLUMN expert_direction.expert_id IS 'Идентификатор эксперта';
COMMENT ON COLUMN expert_direction.direction_id IS 'Идентификатор направления';

CREATE TABLE conflict_of_interest (
    conflict_id integer GENERATED ALWAYS AS IDENTITY,
    expert_id integer NOT NULL,
    application_id integer NOT NULL,
    result varchar(30) NOT NULL DEFAULT 'ожидает рассмотрения',
    detected_at date NOT NULL,
    considered_at date,
    CONSTRAINT pk_conflict_of_interest PRIMARY KEY (conflict_id),
    CONSTRAINT uq_conflict_expert_application UNIQUE (expert_id, application_id),
    CONSTRAINT fk_conflict_of_interest_expert FOREIGN KEY (expert_id) REFERENCES expert (expert_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_conflict_of_interest_application FOREIGN KEY (application_id) REFERENCES grant_application (application_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_conflict_result CHECK (result IN ('ожидает рассмотрения', 'отвод', 'допущено с декларацией')),
    CONSTRAINT ck_conflict_result_date CHECK ((result = 'ожидает рассмотрения' AND considered_at IS NULL) OR (result != 'ожидает рассмотрения' AND considered_at IS NOT NULL)),
    CONSTRAINT ck_conflict_dates CHECK (considered_at IS NULL OR considered_at >= detected_at)
);
COMMENT ON TABLE conflict_of_interest IS 'Конфликты интересов';
COMMENT ON COLUMN conflict_of_interest.conflict_id IS 'Идентификатор конфликта';
COMMENT ON COLUMN conflict_of_interest.expert_id IS 'Идентификатор эксперта';
COMMENT ON COLUMN conflict_of_interest.application_id IS 'Идентификатор заявки';
COMMENT ON COLUMN conflict_of_interest.result IS 'Результат рассмотрения';
COMMENT ON COLUMN conflict_of_interest.detected_at IS 'Дата выявления';
COMMENT ON COLUMN conflict_of_interest.considered_at IS 'Дата рассмотрения';

CREATE TABLE conflict_basis (
    conflict_id integer NOT NULL,
    basis_type_id integer NOT NULL,
    CONSTRAINT pk_conflict_basis PRIMARY KEY (conflict_id, basis_type_id),
    CONSTRAINT fk_conflict_basis_conflict FOREIGN KEY (conflict_id) REFERENCES conflict_of_interest (conflict_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_conflict_basis_basis_type FOREIGN KEY (basis_type_id) REFERENCES conflict_basis_type (basis_type_id) ON DELETE RESTRICT ON UPDATE RESTRICT
);
COMMENT ON TABLE conflict_basis IS 'Основания конфликта интересов';
COMMENT ON COLUMN conflict_basis.conflict_id IS 'Идентификатор конфликта';
COMMENT ON COLUMN conflict_basis.basis_type_id IS 'Идентификатор типа основания';

CREATE TABLE assignment (
    assignment_id integer GENERATED ALWAYS AS IDENTITY,
    expert_id integer NOT NULL,
    application_id integer NOT NULL,
    type varchar(20) NOT NULL DEFAULT 'основная',
    assigned_at date NOT NULL,
    cancelled_at date,
    CONSTRAINT pk_assignment PRIMARY KEY (assignment_id),
    CONSTRAINT uq_assignment_expert_application UNIQUE (expert_id, application_id),
    CONSTRAINT fk_assignment_expert FOREIGN KEY (expert_id) REFERENCES expert (expert_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_assignment_application FOREIGN KEY (application_id) REFERENCES grant_application (application_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_assignment_type CHECK (type IN ('основная', 'дополнительная')),
    CONSTRAINT ck_assignment_cancel_date CHECK (cancelled_at IS NULL OR cancelled_at >= assigned_at)
);
COMMENT ON TABLE assignment IS 'Назначения экспертов на заявки';
COMMENT ON COLUMN assignment.assignment_id IS 'Идентификатор назначения';
COMMENT ON COLUMN assignment.expert_id IS 'Идентификатор эксперта';
COMMENT ON COLUMN assignment.application_id IS 'Идентификатор заявки';
COMMENT ON COLUMN assignment.type IS 'Тип назначения';
COMMENT ON COLUMN assignment.assigned_at IS 'Дата назначения';
COMMENT ON COLUMN assignment.cancelled_at IS 'Дата отмены';

CREATE TABLE score (
    assignment_id integer NOT NULL,
    comp_criterion_id integer NOT NULL,
    points smallint NOT NULL,
    comment_text text,
    CONSTRAINT pk_score PRIMARY KEY (assignment_id, comp_criterion_id),
    CONSTRAINT fk_score_assignment FOREIGN KEY (assignment_id) REFERENCES assignment (assignment_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT fk_score_competition_criterion FOREIGN KEY (comp_criterion_id) REFERENCES competition_criterion (comp_criterion_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_score_points CHECK (points >= 0 AND points <= 10)
);
COMMENT ON TABLE score IS 'Оценки по критериям';
COMMENT ON COLUMN score.assignment_id IS 'Идентификатор назначения';
COMMENT ON COLUMN score.comp_criterion_id IS 'Идентификатор критерия конкурса';
COMMENT ON COLUMN score.points IS 'Баллы';
COMMENT ON COLUMN score.comment_text IS 'Текст комментария';

CREATE TABLE conclusion (
    assignment_id integer NOT NULL,
    body text NOT NULL,
    recommendation varchar(40) NOT NULL,
    concluded_at date NOT NULL,
    CONSTRAINT pk_conclusion PRIMARY KEY (assignment_id),
    CONSTRAINT fk_conclusion_assignment FOREIGN KEY (assignment_id) REFERENCES assignment (assignment_id) ON DELETE RESTRICT ON UPDATE RESTRICT,
    CONSTRAINT ck_conclusion_recommendation CHECK (recommendation IN ('рекомендовать', 'рекомендовать с доработкой', 'не рекомендовать'))
);
COMMENT ON TABLE conclusion IS 'Заключения экспертов';
COMMENT ON COLUMN conclusion.assignment_id IS 'Идентификатор назначения';
COMMENT ON COLUMN conclusion.body IS 'Текст заключения';
COMMENT ON COLUMN conclusion.recommendation IS 'Рекомендация';
COMMENT ON COLUMN conclusion.concluded_at IS 'Дата заключения';
-- КОНЕЦ ФАЙЛА: 01_schema.sql