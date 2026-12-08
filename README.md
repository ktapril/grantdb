# База данных экспертной оценки грантовых заявок

## 1. Проверка и установка Docker Desktop с WSL 2

Для запуска проекта используется Docker Desktop с движком Linux-контейнеров и WSL 2.

### 1.1. Проверка среды

Откройте PowerShell и выполните команды:

```powershell
docker --version
docker compose version
wsl --version
docker info
```

Назначение команд:

- `docker --version` проверяет наличие Docker CLI.
- `docker compose version` проверяет наличие Docker Compose.
- `wsl --version` показывает установленную версию WSL. Требуется версия 2.1.5 или новее.
- `docker info` проверяет, запущен ли движок Docker и отвечает ли он на команды.

Первые две команды подтверждают только наличие программ. Они не гарантируют, что Docker Desktop установлен и запущен.

Если все четыре команды выполнены без ошибок и версия WSL не ниже 2.1.5, переходите к разделу 2.

### 1.2. Если Docker Engine не отвечает

Если команды `docker --version` и `docker compose version` работают, но `docker info` не может подключиться к серверу, проверьте наличие Docker Desktop:

1. Откройте меню «Пуск» и найдите Docker Desktop.
2. Дополнительно можно открыть «Параметры» → «Приложения» → «Установленные приложения» и выполнить поиск Docker.

Если Docker Desktop установлен, но не запущен, откройте его и дождитесь запуска движка. Затем повторите:

```powershell
docker info
```

Если подключение по-прежнему не работает, проверьте WSL и аппаратную виртуализацию по подразделам 1.3 и 1.4. После этого перезапустите Docker Desktop.

Если Docker Desktop отсутствует, выполните установку по подразделам 1.3–1.6.

### 1.3. Проверка и обновление WSL

Если команда `wsl` отсутствует, откройте PowerShell от имени администратора и выполните:

```powershell
wsl --install
```

Перезагрузите компьютер, затем выполните:

```powershell
wsl --update
wsl --version
```

Если WSL уже установлен, но команда `wsl --version` не показывает номер версии или показывает версию ниже 2.1.5, выполните:

```powershell
wsl --update
wsl --version
```

При необходимости запустите PowerShell от имени администратора.

После обновления требуется версия не ниже 2.1.5. Если версия после обновления всё ещё ниже требуемой, остановите установку и передайте руководителю проекта вывод команд `wsl --version` и `wsl --update`.

Если Docker Desktop уже был запущен до обновления WSL, перезапустите его.

### 1.4. Проверка аппаратной виртуализации

1. Откройте Диспетчер задач.
2. Перейдите в раздел «Производительность» → «ЦП».
3. Найдите строку «Виртуализация».

Требуется значение «Включено».

Если виртуализация выключена, её необходимо включить в BIOS/UEFI. Название настройки зависит от производителя процессора и материнской платы. Например, Intel VT-x или AMD SVM.

### 1.5. Установка Docker Desktop

Если Docker Desktop отсутствует, скачайте установщик для Windows с официального сайта:

https://docs.docker.com/desktop/setup/install/windows-install/

Запустите `Docker Desktop Installer.exe`.

На странице Configuration оставьте выбранным параметр `Use WSL 2 instead of Hyper-V`.

Завершите установку. Если установщик попросит перезагрузить компьютер, выполните перезагрузку.

### 1.6. Первый запуск Docker Desktop

1. Запустите Docker Desktop из меню «Пуск».
2. Примите условия использования, если появится соответствующее окно.
3. Вход в аккаунт можно пропустить.
4. Дождитесь запуска Docker Engine.

Для Windows 11 Home используется режим Linux-контейнеров через WSL 2.

Настройки ресурсов Docker Desktop оставьте по умолчанию. Не задавайте дополнительные ограничения памяти и процессоров.

После установки закройте и заново откройте PowerShell. Повторите проверку:

```powershell
docker --version
docker compose version
wsl --version
docker info
```

Если все проверки пройдены, переходите к следующему разделу.

## 2. Среда разработки и структура проекта

Для разработки и редактирования файлов проекта используется Visual Studio Code (VS Code).

В редакторе выполняются:
- написание и редактирование SQL-файлов;
- работа с конфигурацией Docker Compose;
- редактирование документации README;
- просмотр структуры проекта и изменений в Git.

Для выполнения команд используется встроенный терминал VS Code с профилем PowerShell. Через него запускаются Docker Compose, PostgreSQL и команды Git.

Проект размещается в каталоге:

```text
C:\projects\grants_db
```

Открыть проект в VS Code можно из PowerShell:

```powershell
cd C:\projects\grants_db
code .
```

Ниже приведена локальная структура проекта. Файл .env создаётся отдельно на компьютере пользователя и не входит в репозиторий GitHub.

Структура проекта:

```text
grants_db/
├── .env
├── .gitignore
├── README.md
├── docker-compose.yml
└── sql/
    ├── 00_reset.sql
    ├── 01_schema.sql
    └── 02_indexes.sql
```

Файл `.env` содержит локальные настройки подключения к PostgreSQL и не публикуется в GitHub. Файл `.gitignore` исключает его из отслеживания Git.

SQL-файлы необходимо сохранять в кодировке UTF-8. При создании файлов в VS Code следует проверять расширение и кодировку в строке состояния редактора.

## 3. Настройка файла .env

В корневом каталоге проекта должен находиться локальный файл `.env`. Он содержит параметры первоначальной настройки PostgreSQL.

Если файл ещё не создан, создайте его в VS Code через панель Explorer: New File → `.env`.

Содержимое файла:

```env
POSTGRES_DB=grants_db
POSTGRES_USER=grants_user
POSTGRES_PASSWORD=YOUR_PASSWORD
```

До первого запуска контейнера замените YOUR_PASSWORD на собственный пароль. Не оставляйте это значение без изменений.
Файл `.env` не должен попадать в GitHub. Он добавлен в `.gitignore`, поэтому Git не отслеживает его изменения.

Не публикуйте файл `.env` и не передавайте его другим пользователям.

**Важно:** переменные `POSTGRES_DB`, `POSTGRES_USER` и `POSTGRES_PASSWORD` применяются образом PostgreSQL при первой инициализации пустого тома. Если база уже создана, изменение `POSTGRES_PASSWORD` в `.env` не меняет пароль существующего пользователя. Изменение пароля описано в разделе 11.
## 4. Запуск PostgreSQL

Перед выполнением команд Docker Compose откройте корневой каталог проекта во встроенном терминале VS Code с профилем PowerShell или в отдельном окне PowerShell:

```powershell
cd C:\projects\grants_db
```

Запустите контейнер:

```powershell
docker compose up -d
```

При первом запуске Docker загрузит образ PostgreSQL 18. Для этого требуется подключение к интернету.

Проверьте состояние контейнера:

```powershell
docker compose ps
```

Дождитесь состояния `healthy`.

Если контейнер не запускается или не становится готовым, посмотрите журналы:

```powershell
docker compose logs db
```

В проекте используется один контейнер PostgreSQL с именем `grants_pg`.

## 5. Проверка подключения к PostgreSQL

После запуска контейнера проверьте версию сервера:

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "SELECT version();"
```

Проверьте кодировку:

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "SHOW server_encoding;"
```

Ожидаемое значение кодировки: `UTF8`.

## 6. Создание схемы и таблиц

SQL-файлы необходимо выполнять строго по порядку.

**Шаг 1. Сброс и создание схемы**

```powershell
docker compose exec db psql -U grants_user -d grants_db -v ON_ERROR_STOP=1 -f /sql/00_reset.sql
```

**Шаг 2. Создание таблиц и ограничений**

```powershell
docker compose exec db psql -U grants_user -d grants_db -v ON_ERROR_STOP=1 -f /sql/01_schema.sql
```

**Шаг 3. Создание дополнительных индексов**

```powershell
docker compose exec db psql -U grants_user -d grants_db -v ON_ERROR_STOP=1 -f /sql/02_indexes.sql
```

Параметр `ON_ERROR_STOP=1` останавливает выполнение SQL-файла при первой ошибке.

Файл `00_reset.sql` удаляет существующую схему `grants` вместе со всеми объектами внутри неё и создаёт её заново. При повторном выполнении этого файла данные схемы будут потеряны.

## 7. Проверка результата создания структуры

После выполнения SQL-файлов проверьте наличие таблиц и объектов базы данных.

### 7.1. Количество таблиц

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "SELECT COUNT(*) AS table_count FROM information_schema.tables WHERE table_schema = 'grants' AND table_type = 'BASE TABLE';"
```

Ожидаемый результат: **13 таблиц**.

### 7.2. Количество ограничений

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "SELECT contype, COUNT(*) AS constraint_count FROM pg_constraint WHERE connamespace = 'grants'::regnamespace GROUP BY contype ORDER BY contype;"
```

Ожидаемые значения:

| Тип | Количество | Назначение |
|---|---:|---|
| p | 13 | Первичные ключи |
| f | 15 | Внешние ключи |
| u | 9 | Уникальные ограничения |
| c | 9 | Проверочные ограничения CHECK |

Тип `n` (NOT NULL), если он присутствует в результате, в указанное количество не входит.

### 7.3. Количество столбцов-идентификаторов

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "SELECT COUNT(*) AS identity_count FROM information_schema.columns WHERE table_schema = 'grants' AND is_identity = 'YES';"
```

Ожидаемый результат: **9 столбцов-идентификаторов**.

### 7.4. Количество дополнительных индексов

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "SELECT COUNT(*) AS index_count FROM pg_indexes WHERE schemaname = 'grants' AND indexname LIKE 'idx_%';"
```

Ожидаемый результат: **8 дополнительных индексов**.

### 7.5. Просмотр таблиц и структуры

Для вывода списка таблиц:

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "\dt grants.*"
```

Для просмотра структуры таблицы `direction`:

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "\d grants.direction"
```

Эти команды позволяют проверить имена таблиц, столбцы, типы данных, ключи и ограничения.

## 8. Остановка и удаление контейнера

Остановить контейнер, сохранив его и данные:

```powershell
docker compose stop
```

Повторно запустить остановленный контейнер:

```powershell
docker compose start
```

Удалить контейнер и связанные с ним ресурсы Compose, сохранив именованный том с данными:

```powershell
docker compose down
```

Полный сброс базы данных с удалением тома:

```powershell
docker compose down -v
```

**Внимание:** команда `docker compose down -v` удаляет контейнер и том `grants_pgdata`. Все данные базы будут безвозвратно удалены.

После полного сброса необходимо заново выполнить SQL-файлы `00_reset.sql`, `01_schema.sql` и `02_indexes.sql`.

Не используйте эту команду для смены пароля.

## 9. Проверка сохранения данных в томе

Проверка подтверждает, что данные PostgreSQL сохраняются не только при остановке контейнера, но и после его удаления с последующим созданием нового контейнера.

### 9.1. Создание проверочной таблицы

Создайте обычную таблицу в схеме `public`:

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "CREATE TABLE public.volume_persistence_test (test_value text);"
```

Добавьте одну запись:

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "INSERT INTO public.volume_persistence_test (test_value) VALUES ('volume test passed');"
```

Временные таблицы `TEMP` для этой проверки не подходят: они исчезают после закрытия соединения.

### 9.2. Проверка после остановки и запуска контейнера

Остановите контейнер:

```powershell
docker compose stop
```

Запустите его:

```powershell
docker compose start
```

Дождитесь состояния `healthy`:

```powershell
docker compose ps
```

Прочитайте запись:

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "SELECT * FROM public.volume_persistence_test;"
```

Строка `volume test passed` должна сохраниться.

### 9.3. Проверка после удаления и повторного создания контейнера

Удалите контейнер без удаления тома:

```powershell
docker compose down
```

Создайте новый контейнер:

```powershell
docker compose up -d
```

Дождитесь состояния `healthy`:

```powershell
docker compose ps
```

Повторно прочитайте запись:

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "SELECT * FROM public.volume_persistence_test;"
```

Строка должна сохраниться и после создания нового контейнера. Это подтверждает, что данные находятся в именованном томе `grants_pgdata`.

### 9.4. Удаление проверочной таблицы

После проверки удалите временный объект:

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "DROP TABLE public.volume_persistence_test;"
```

Убедитесь, что таблица отсутствует:

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "SELECT COUNT(*) AS remaining_tables FROM information_schema.tables WHERE table_schema = 'public' AND table_name = 'volume_persistence_test';"
```

Ожидаемый результат: `0`.

Если бы при удалении контейнера использовалась команда `docker compose down -v`, том был бы удалён, а вместе с ним исчезли бы и данные базы.

## 10. Экономия ресурсов компьютера

Проект использует один контейнер PostgreSQL. Дополнительные сервисы не запускаются, ограничения памяти и процессоров в конфигурации не заданы.

Для компьютера с 8 ГБ оперативной памяти рекомендуется:

- не запускать одновременно ненужные тяжёлые приложения;
- после завершения работы останавливать контейнер командой `docker compose stop`;
- при необходимости закрывать Docker Desktop через меню приложения (`Quit`).

Если Windows начинает заметно тормозить, а процесс `Vmmem` или `VmmemWSL` занимает много памяти:

1. Закройте лишние программы и вкладки браузера.
2. При необходимости выполните в PowerShell:

```powershell
wsl --shutdown
```

Команда останавливает все работающие экземпляры WSL, включая среду Docker Desktop. Для дальнейшей работы потребуется снова запустить Docker Desktop.

Постоянные ограничения ресурсов через `.wslconfig` без предварительной диагностики вводить не нужно.

## 11. Типичные ошибки

### Docker Desktop не запущен или не установлен

Если Docker CLI установлен, но движок не отвечает, проверьте:

```powershell
docker info
```

Если Docker Desktop установлен, откройте его и дождитесь запуска движка.

Если Docker Desktop отсутствует, выполните установку по разделу 1.

### Требуется обновление WSL

Выполните:

```powershell
wsl --update
```

Затем проверьте версию:

```powershell
wsl --version
```

### Виртуализация выключена

Проверьте состояние виртуализации в Диспетчере задач: «Производительность» → «ЦП». Если виртуализация выключена, включите её в BIOS/UEFI.

### Порт 5433 занят

Проверьте, какой процесс использует порт:

```powershell
Get-NetTCPConnection -LocalPort 5433
```

Если порт занят, можно изменить внешний порт в `docker-compose.yml`.

Вместо:

```yaml
ports:
  - "127.0.0.1:5433:5432"
```

укажите свободный порт, например:

```yaml
ports:
  - "127.0.0.1:5434:5432"
```

Внутренний порт PostgreSQL остаётся `5432`. После изменения конфигурации пересоздайте контейнер:

```powershell
docker compose down
docker compose up -d
```

При подключении внешних программ используйте новый порт.

### Ошибка relation already exists

Ошибка означает, что объект с таким именем уже существует.

Если требуется повторно создать схему, выполните SQL-файлы в правильном порядке, начиная с `00_reset.sql`. Помните, что этот файл удаляет все объекты и данные схемы `grants`.

### Ошибка чтения SQL-файла

Проверьте кодировку файла. SQL-файлы должны быть сохранены в UTF-8 без BOM.

Также проверьте, что имя файла не содержит лишнего расширения `.txt`.

### Изменение пароля PostgreSQL

Изменение `POSTGRES_PASSWORD` в `.env` не меняет пароль уже созданного пользователя. Эта переменная применяется при первой инициализации пустого тома.

Команды из этого README подключаются к PostgreSQL изнутри контейнера и не требуют ввода пароля. Для подключения внешней программы, например DBeaver, используется пароль пользователя PostgreSQL.

Изменить пароль существующего пользователя можно командой:

```powershell
docker compose exec db psql -U grants_user -d grants_db -c "ALTER ROLE grants_user WITH PASSWORD 'NEW_PASSWORD';"
```

Вместо `NEW_PASSWORD` укажите новый пароль. Для этой команды используйте только латинские буквы, цифры, символы `_` и `-`. Не используйте кавычки, знак доллара, обратный апостроф и пробелы.

После смены пароля обновите значение `POSTGRES_PASSWORD` в `.env`.

Альтернативный способ без указания пароля в тексте команды:

```powershell
docker compose exec db psql -U grants_user -d grants_db
```

В открывшейся консоли PostgreSQL выполните:

```sql
\password grants_user
```

Введите новый пароль по запросу.

## 12. Почему PostgreSQL 18

В проекте используется образ `postgres:18`.

PostgreSQL 18 выпущен 25 сентября 2025 года. Согласно официальной политике версионирования, поддержка этой основной версии запланирована до 14 ноября 2030 года.

На 9 декабря 2026 года актуальным обновлением ветки PostgreSQL 18 является версия 18.7, выпущенная 12 ноября 2026 года.

PostgreSQL 19 выпущен 19 ноября 2026 года, однако его новые возможности не требуются для реализации рассматриваемой базы данных.

Образ postgres:18 фиксирует основную версию PostgreSQL, но не конкретную минорную версию. При выходе обновлений внутри ветки 18 образ можно обновить командами:
docker compose pull db
docker compose up -d


Перед обновлением рекомендуется убедиться, что важные данные сохранены. Именованный том grants_pgdata при обычном обновлении контейнера не удаляется. Точную версию сервера можно проверить запросом:
```powershell
docker compose exec db psql -U grants_user -d grants_db -c "SELECT version();"
```

Официальные источники:

- Политика поддержки версий PostgreSQL: https://www.postgresql.org/support/versioning/
- Выпуск PostgreSQL 18.7: https://www.postgresql.org/docs/release/18.7/
- Выпуск PostgreSQL 19: https://www.postgresql.org/about/news/postgresql-19-released/
- Установка Docker Desktop для Windows: https://docs.docker.com/desktop/setup/install/windows-install/
- Docker Desktop с WSL 2: https://docs.docker.com/desktop/features/wsl/