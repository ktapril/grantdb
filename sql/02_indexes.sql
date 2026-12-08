-- Версия 1.0, этап 1
SET search_path TO grants;

-- Индекс для ускорения соединений заявок с конкурсами
CREATE INDEX idx_grant_application_competition_id ON grant_application (competition_id);

-- Индекс для ускорения соединений заявок с направлениями
CREATE INDEX idx_grant_application_direction_id ON grant_application (direction_id);

-- Индекс для ускорения соединений назначений с заявками
CREATE INDEX idx_assignment_application_id ON assignment (application_id);

-- Индекс для ускорения соединений конфликтов интересов с заявками
CREATE INDEX idx_conflict_of_interest_application_id ON conflict_of_interest (application_id);

-- Индекс для ускорения соединений критериев конкурса с критериями
CREATE INDEX idx_competition_criterion_criterion_id ON competition_criterion (criterion_id);

-- Индекс для ускорения соединений оценок с критериями конкурса
CREATE INDEX idx_score_comp_criterion_id ON score (comp_criterion_id);

-- Индекс для ускорения соединений оснований конфликта с типами оснований
CREATE INDEX idx_conflict_basis_basis_type_id ON conflict_basis (basis_type_id);

-- Индекс для ускорения соединений направлений экспертизы с направлениями
CREATE INDEX idx_expert_direction_direction_id ON expert_direction (direction_id);
-- КОНЕЦ ФАЙЛА: 02_indexes.sql