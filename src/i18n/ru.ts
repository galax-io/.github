import type { Strings } from './types';

export const ru: Strings = {
  meta: {
    title: 'Galaxio — Одна экосистема. Много движущихся частей.',
    description:
      'Galaxio Team разрабатывает плагины для Gatling, плагины для AI-агентов, CLI, шаблоны проектов и spec-driven методологию нагрузочного тестирования.',
  },
  nav: { products: 'Продукты', community: 'Сообщество', origin: 'Истоки', priority: 'Приоритет' },
  theme: { label: 'Тема', system: 'Системная', light: 'Светлая', dark: 'Тёмная' },
  language: 'Язык',
  cloud: {
    status: 'скоро',
    description: 'Облачный сервис Galaxio.',
    groupNote: 'Главный продукт',
  },
  hero: {
    eyebrow: 'Open-source · Инженерия производительности',
    headline: ['Одна экосистема.', 'Много движущихся частей.'],
    lede: 'Мы делаем *плагины*, CLI, шаблоны проектов и переносимые плагины для *AI-агентов* — для Gatling и смежных экосистем нагрузочного тестирования.',
    ctaExplore: 'Экосистема',
    ctaRepos: 'Репозитории',
    ctaDigest: 'Дайджест',
    ctaDigestLabel: 'Открыть канал Galaxio Performance Digest в Telegram',
    facts: 'Open-source · Maven Central · Go · AI Skills',
    quickstartTitle: 'Быстрый старт',
    quickstartTabs: { cli: 'CLI', plugin: 'Плагин', ai: 'AI' },
  },
  products: {
    tag: 'Индекс / Продукты',
    title: 'Все *движущиеся* части.',
    kicker:
      'Плагины для Gatling, плагины для AI-агентов, CLI, шаблоны проектов и spec-driven методология. Откройте любой репозиторий, чтобы увидеть реальный пример использования и перейти к README.',
    startHere: 'С чего начать',
    allFilter: 'Все',
    filterLabel: 'Фильтр репозиториев по категориям',
    about: '// О продукте',
    highlights: '// Ключевое',
    readme: 'Читать README',
    repository: 'Репозиторий ↗',
    copy: 'Копировать',
    copied: 'Скопировано',
    archived: 'В архиве',
    statuses: {
      'pre-1.0': 'Pre-1.0',
      research: 'Исследование и дизайн',
    },
    flagships: {
      cli: 'CLI на Go: скаффолдинг, генераторы OpenAPI/HAR/Postman и отчёты Gatling.',
      plugins: 'Плагины Kafka, JDBC, AMQP и Picatinny в Maven Central.',
      ai: 'Galaxio Performance Kit для Claude Code, Codex и Cursor.',
      opennfr: 'Формат NFR нагрузочного тестирования на JSON Schema без привязки к инструменту.',
    },
    groups: {
      plugins: {
        label: 'Плагины Gatling',
        note: 'Публикуются в Maven Central под org.galaxio',
      },
      ai: {
        label: 'AI-плагины',
        note: 'Наша инженерная практика, переносимая между агентами',
      },
      platform: {
        label: 'Ядро / Платформа',
        note: 'Скаффолдинг, шаблоны и CLI, который их связывает',
      },
      method: {
        label: 'Методология / Процесс',
        note: 'Spec-driven разработка для задач производительности',
      },
      tooling: {
        label: 'Инструменты / Инфраструктура',
        note: 'Вспомогательный состав',
      },
    },
    items: {
      'gatling-kafka-plugin': {
        summary: 'Плагин протокола Kafka — produce, request-reply, Avro.',
        detail:
          'Плагин протокола Kafka для Gatling. Сценарии produce-only и request-reply с обычной сериализацией, хелперами Avro4s и интеграцией со Schema Registry. Корреляция ответов настраивается на уровне протокола и отслеживается общим консьюмером.',
        bullets: [
          'Produce-only через kafka("name").topic(...).send(...)',
          'Request-reply с корреляцией matchByValue / matchByMessage',
          'Avro4s + Schema Registry или собственный Kafka Serde[T]',
        ],
      },
      'gatling-jdbc-plugin': {
        summary: 'Плагин JDBC — SQL, батчи, хранимые процедуры, HikariCP.',
        detail:
          'Выполняйте SQL-запросы, вставки, обновления, батчевые операции, сырой SQL и хранимые процедуры в любой JDBC-совместимой базе — с пулом соединений HikariCP и проверками результата. Драйверы вендоров в поставку не входят: добавьте тот, что нужен вашей базе.',
        bullets: [
          'Подготовленные запросы query / queryP, insertInto, rawSql, batch, call',
          'Пул HikariCP с выделенным блокирующим executor',
          'Проверки: allResults, simpleCheck, Gatling EL внутри SQL',
        ],
      },
      'gatling-amqp-plugin': {
        summary: 'AMQP / RabbitMQ — publish, request-reply, consume.',
        detail:
          'Плагин протокола AMQP с поддержкой RabbitMQ: паттерны publish, request-reply и consume, пул каналов и publisher confirms. Очереди и обменники можно объявлять прямо из DSL.',
        bullets: [
          'Публикация через queueExchange / directExchange / topicExchange',
          'Request-reply с matchByMessageId или matchByCorrelationId',
          'Полный DSL свойств сообщения, всюду с поддержкой Gatling EL',
        ],
      },
      'gatling-picatinny': {
        summary: 'Расширения DSL — фидеры, транзакции, JWT, Redis, конфигурация.',
        detail:
          'Готовые к продакшену хелперы поверх базового DSL Gatling: структурированная конфигурация, фидеры данных на Faker, подписанные JWT, сценарии поверх Redis, переиспользуемые блоки транзакций, проверки NFR и маскирование секретов в логах.',
        bullets: [
          'SimulationConfig — общие baseUrl / intensity / длительности с переопределением через -D',
          'Фидеры Faker API, HC Vault, CSV и телефонных номеров',
          'JWT (HS/RS/ES), транзакции с собственной статистикой задержек',
          'Gatling 3.13.x начиная с 1.12.0 · Scala 2.13 · Java 17+',
        ],
      },
      'ai-plugins': {
        summary: 'Galaxio Performance Kit для Cursor, Claude Code и Codex.',
        detail:
          'Инженерные практики Galaxio, упакованные в переносимые плагины для агентов. Плагин пишется один раз: одно дерево skills/ на плагин генерирует манифесты Cursor, Claude Code и Codex из общего исходника. В комплекте galaxio-gatling — нагрузочное тестирование на Gatling JVM в стиле Galaxio.',
        bullets: [
          'galaxio-gatling — Gatling 3.9.x–3.15.x, Scala/Java/Kotlin',
          'sbt, Maven или Gradle · Picatinny · HTTP/JDBC/JMS/Kafka/AMQP',
          'Сгенерированные манифесты не правятся руками — npm run check ловит расхождения',
          'Apache-2.0 · Node >= 22 · стандарт Agent Skills',
        ],
      },
      'galaxio-cli': {
        summary:
          'CLI — разворачивает проекты, генерирует скрипты из API-спецификаций, сводит прогоны Gatling.',
        detail:
          'CLI на Go для процессов нагрузочного тестирования на Gatling. Разворачивает готовые к компиляции проекты из шаблонов, генерирует скрипты Gatling из Swagger/OpenAPI, записей HAR или коллекций Postman и показывает сводку завершённого прогона Gatling командой report gatling. Реестр по умолчанию уже прописан, поэтому поиск шаблонов работает без настройки.',
        bullets: [
          'template init / list — развернуть проект и посмотреть доступные шаблоны',
          'generate swagger / har / postman — скрипты из готовой спецификации API',
          'report gatling — сводка прогона в терминале или stats.json / global_stats.json',
          'doctor — проверка конфигурации и доступа к реестру · update — самообновление',
          'macOS, Linux, Windows · go install, shell-установщик или Docker',
        ],
      },
      'templates-gatling': {
        summary: 'Готовые к компиляции шаблоны Gatling для Scala, Java и Kotlin.',
        detail:
          'Набор шаблонов Gatling для galaxio-cli. Шесть готовых к компиляции шаблонов: Scala, Java и Kotlin на sbt, Maven и Gradle, с опциональными модулями плагинов Kafka, JDBC и AMQP, которые подключаются по требованию.',
        bullets: [
          'scala-sbt · scala-gradle · java-maven · java-gradle · kotlin-maven · kotlin-gradle',
          'Опциональные слои Kafka / JDBC / AMQP через параметры *PluginEnabled',
          'Любой параметр переопределяется через --set или YAML-файл --values',
        ],
      },
      'galaxio-template-registry': {
        summary: 'Версионируемый реестр шаблонов и метаданных.',
        detail:
          'Реестр по умолчанию, из которого читает galaxio-cli. Хранит версионируемые шаблоны проектов и их метаданные, чтобы CLI мог сопоставить версию набора с релизом на GitHub и развернуть проект из него. Переключать CLI на другой источник нужно, только если требуется приватный.',
        bullets: [
          'Источник по умолчанию — github:galax-io/galaxio-template-registry',
          'Версия набора разрешается в тег релиза на GitHub',
          'Свой реестр подключается через template configure --registry',
        ],
      },
      'demo-repository': {
        summary: 'Автономный мультипротокольный демо-стенд Gatling и руководство.',
        detail:
          'Запускаемый стенд на Docker Compose и справочник в формате Diátaxis с нативными сценариями Gatling для HTTP, PostgreSQL/JDBC, Apache Kafka (JSON и Avro со Schema Registry) и RabbitMQ/AMQP с Picatinny и galaxio report gatling.',
        bullets: [
          'Debug, Stability и MaxPerformance для HTTP, JDBC, Kafka и AMQP · MixedLoad — HTTP-смесь из посетителей и покупателей',
          'Запускается в образе gatling-sbt-runtime или локально на JDK 17 + sbt',
          'Все порты сервисов привязаны только к 127.0.0.1 для безопасного локального запуска',
          'Apache-2.0 · документация Diátaxis (tutorial, how-to, reference, explanation)',
        ],
      },
      'spec-kit-performance': {
        summary: 'Методология spec-driven-разработки для нагрузочного тестирования.',
        detail:
          'Методология spec-driven-разработки для нагрузочного тестирования и тестирования производительности, построенная на GitHub spec-kit. Она фиксирует практики нагрузочного тестирования в виде утверждённой конституции, поэтому работа идёт управляемым и прослеживаемым конвейером с гейтами, а не набором разрозненных скриптов.',
        bullets: [
          'Четыре фазы и две точки входа — bootstrap, order, spec & plan, build & run',
          'NFR в прозе -> уточнение -> SLO в формате EARS -> машиночитаемый nfr.yml',
          'Поставляется как бандл spec-kit: preset + extension + workflow',
          'Статус: исследование и проектирование — дизайн лежит в docs/',
        ],
      },
      opennfr: {
        summary:
          'Единый формат требований к нагрузочному тесту и отчётов оценки, не называющий ни одного инструмента.',
        detail:
          'Формат нефункциональных требований и отчётов оценки, не зависящий от инструмента. Две JSON-схемы — RequirementSet и EvaluationReport — задают структуру документов, а набор примеров проверяется по ним на каждом коммите. Требование один раз называет свои запросы, а дальше идут criteria — что должно выполняться — и guards — был ли осмысленным сам прогон, который эти запросы породил. Ни одного инструмента в документе не названо, и этим свойством формат не поступится. Пока документ никто не исполняет и не оценивает: его можно написать, провалидировать, отревьюить и версионировать, но не запустить.',
        bullets: [
          'Две JSON-схемы: RequirementSet (требования) и EvaluationReport (результаты оценки)',
          'selector задаёт запросы · criteria что должно выполняться · guards корректность прогона',
          'Предикат структурный — metric / aggregation / op / threshold / unit, разбирать выражения не нужно',
          'Guard ловит прогон, который целился в 200 rps, выдал 5 и всё равно остался зелёным',
        ],
      },
      'sbt-schema-registry-plugin': {
        summary:
          'SBT-плагин для Confluent Schema Registry — скачивание, регистрация и проверка совместимости.',
        detail:
          'Добавляет задачи sbt для скачивания, регистрации и проверки совместимости схем Avro, Protobuf и JSON Schema в Confluent Schema Registry — так схемы, которые читает ваш генератор кода, остаются согласованными с реестром. Поддерживает sbt 1 и sbt 2.',
        bullets: [
          'Скачивание, регистрация и проверка совместимости схем Avro, Protobuf и JSON Schema',
          'Держит локальные схемы согласованными с реестром на sbt 1 и sbt 2',
          'Работает в паре с поддержкой Avro в gatling-kafka-plugin',
        ],
      },
      'docker-images': {
        summary: 'Образы для CI/CD Galaxio и локальной разработки.',
        detail:
          'Контейнерные образы для пайплайнов CI/CD Galaxio и локальных окружений разработки — зафиксированные тулчейны, чтобы прогон Gatling вёл себя одинаково на ноутбуке и в CI.',
        bullets: [
          'Образы для CI/CD и локальной разработки',
          'Зафиксированные версии JDK и сборочных инструментов',
          'Воспроизводимость у разных CI-провайдеров',
        ],
      },
      parsec: {
        summary:
          'Примитивы результатов нагрузочного теста на Go — одна модель для всех инструментов, начиная с Gatling.',
        detail:
          'Одна каноническая модель результатов нагрузочного теста и по декодеру на каждый инструмент, который их порождает. Появился потому, что Gatling с версии 3.13.5 перестал генерировать stats.json, а с 3.13.0 пишет simulation.log в недокументированном бинарном формате, который читает только ровно та же версия Gatling. Сегодня читает Gatling — и старый текстовый лог, и новый бинарный, каждый ограничен диапазоном версий, который реально проверен эталонным корпусом, — дальше JMeter, k6, Locust и Яндекс.Танк. Статистику библиотека не считает: подсчёты, перцентили и ряды остаются на стороне потребителя, чтобы не подгонять один общий аккумулятор под все вопросы сразу.',
        bullets: [
          'model/ канонические типы · gatling/run находит прогон · gatling/simlog читает его, любой формат',
          'Сегодня: Gatling текстовый 3.11.5–3.12.0 и бинарный 3.13.1–3.15.1; дальше — JMeter, k6, Locust, Яндекс.Танк',
          'Старую версию отвергает, неизвестную новую читает с предупреждением — gatling.WithStrict отвергает и её',
          'MIT · Go 1.25+ · model и gatling зависят только от стандартной библиотеки',
        ],
      },
      'galaxio-evals': {
        summary: 'Публичные поведенческие эвалы, бенчмарки и бейджи.',
        detail:
          'Публичные поведенческие оценки, раннер на Docker/Promptfoo и живые JSON-отчёты для бейджей open-source инструментов Galaxio — начиная с galaxio-gatling из ai-plugins. Детерминированные грейдеры проверяют итоговые артефакты и сами тестируются на положительных и отрицательных контролях.',
        bullets: [
          'Публичные наборы для galaxio-gatling (6 smoke + 2 trigger-кейса)',
          'Отчёты публикуют и pass@k, и надёжность pass^k по нескольким прогонам',
          'Изолированная Docker-песочница на galaxioteam/base-jdk с проверенными бинарниками',
          'Apache-2.0 · Node 22 LTS + pnpm 11',
        ],
      },
    },
    archivedNotes: {
      'galaxio-gatling-pro': 'переехал в ai-plugins как плагин в составе Galaxio Performance Kit',
      'gatling-template.g8': 'заменён на templates-gatling',
    },
  },
  community: {
    tag: 'Индекс / Сообщество',
    title: 'Мы строим вместе с контрибьюторами, *мейнтейнерами* и пользователями.',
    kicker:
      'Мы рады issues, идеям, улучшениям документации и интеграциям, которые помогают экосистеме расти.',
    cards: [
      {
        num: '01 / Код',
        title: 'Смотреть код',
        body: 'Изучите репозитории, разберитесь, как они связаны между собой, и следите за развитием на GitHub.',
      },
      {
        num: '02 / Обратная связь',
        title: 'Тестируйте, сообщайте, улучшайте',
        body: 'Пробуйте инструменты, заводите баг-репорты и запросы фич. Небольшие правки в документации часто быстрее всего упрощают внедрение продукта.',
      },
      {
        num: '03 / Опыт',
        title: 'Делитесь интеграциями',
        body: 'Если вы используете Gatling, k6 или смежные инструменты по-новому, этот опыт помогает нам формировать роадмап.',
      },
      {
        num: '04 / Дайджест',
        title: 'Galaxio Performance Digest',
        body: 'Подборка релизов, практик нагрузочного тестирования и инженерных заметок команды в Telegram.',
      },
    ],
    tg: {
      eye: 'CH-002 · QA Load · Live',
      headline: 'Сигнал, который слушают *все.*',
      body: 'Живое сообщество инженеров по производительности, контрибьюторов и мейнтейнеров Galaxio. Задавайте вопросы, делитесь находками, следите за релизами — на русском, английском и испанском.',
      members: 'Участников',
      active: 'Онлайн',
      languages: 'Языки',
    },
  },
  manifesto: {
    tag: '§ 03 / Истоки',
    title: 'Название *Galaxio* восходит к Галаксии Азимова.',
    p1: '*Галаксия* — это будущее состояние, в котором все планеты, все люди, вся жизнь и даже неживая органическая материя объединены в единый организм.',
    p2: 'Нам близка эта идея, потому что она отражает то, чем мы занимаемся: *координация, масштаб и системы, работающие как одно целое.* Плагины, интеграции и рабочие процессы — те нити, что скрепляют инструментарий нагрузочного тестирования: экосистема прочна ровно настолько, насколько прочны связи между её частями.',
  },
  priority: {
    tag: 'Индекс / Приоритетные задачи',
    title: 'Нужно *срочно*? Возьмём в работу вне очереди.',
    body: 'Критичные фичи и интеграции можно приоритизировать в рамках платной работы. Это самый быстрый путь, когда скорость выпуска важнее ожидания в общей очереди.',
    cta: 'Связаться',
    copyEmailLabel: 'Скопировать hello@galaxio.org',
  },
  footer: {
    about:
      'Open-source плагины, инструменты для агентов и рабочие процессы для нагрузочного тестирования. Названы в честь Галаксии Азимова — координация, масштаб, системы, работающие как одно целое.',
    sections: 'Разделы',
    repositories: 'Репозитории',
    community: 'Сообщество',
    allOnGitHub: 'Всё на GitHub →',
    telegram: 'Telegram — QA Load',
    digest: 'Telegram — Performance Digest',
    githubOrg: 'Организация на GitHub',
    copyright: '© 2026 Galaxio Team · MIT там, где применимо',
    tagline: 'Одна экосистема, много движущихся частей.',
  },
};
