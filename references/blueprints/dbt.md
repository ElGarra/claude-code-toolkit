# Blueprint: dbt + SQL Warehouse

## Stack
- Transformations: dbt 1.8
- Warehouse: BigQuery (adapt profiles.yml for Snowflake/Redshift/Postgres)
- SQL linting: sqlfluff (bigquery dialect)
- Python: {{PYTHON_VERSION}}
- CI: GitHub Actions

## Directory Structure
```
{{PROJECT_NAME}}/
├── models/
│   ├── staging/
│   │   ├── _stg_sources.yml
│   │   └── stg_example__events.sql
│   ├── intermediate/
│   │   └── .gitkeep
│   ├── marts/
│   │   └── .gitkeep
│   └── _schema.yml
├── macros/
│   └── .gitkeep
├── seeds/
│   └── .gitkeep
├── snapshots/
│   └── .gitkeep
├── tests/
│   └── .gitkeep
├── .github/
│   └── workflows/
│       └── ci.yml
├── .gitignore
├── .sqlfluff
├── dbt_project.yml
├── packages.yml
├── profiles.yml.example
└── README.md
```

## Files

### dbt_project.yml
```yaml
name: {{PROJECT_NAME}}
version: "0.1.0"
config-version: 2
profile: {{PROJECT_NAME}}

model-paths: ["models"]
analysis-paths: ["analyses"]
test-paths: ["tests"]
seed-paths: ["seeds"]
macro-paths: ["macros"]
snapshot-paths: ["snapshots"]

clean-targets:
  - target
  - dbt_packages

models:
  {{PROJECT_NAME}}:
    staging:
      +materialized: view
    intermediate:
      +materialized: view
    marts:
      +materialized: table
```

### packages.yml
```yaml
packages:
  - package: dbt-labs/dbt_utils
    version: ">=1.3.0"
  - package: calogica/dbt_expectations
    version: ">=0.10.0"
```

### profiles.yml.example
```yaml
{{PROJECT_NAME}}:
  target: dev
  outputs:
    dev:
      type: bigquery
      method: oauth
      project: your-gcp-project
      dataset: dev_{{PROJECT_NAME}}
      threads: 4
      location: US
```

### models/staging/_stg_sources.yml
```yaml
version: 2

sources:
  - name: example
    description: "Example source — replace with your actual source"
    # database: your-project  # uncomment for BigQuery
    # schema: your_dataset    # uncomment for BigQuery
    freshness:
      warn_after: {count: 24, period: hour}
      error_after: {count: 48, period: hour}
    loaded_at_field: _loaded_at
    tables:
      - name: events
        description: "Raw events table"
        columns:
          - name: event_id
            description: "Primary key"
            tests:
              - unique
              - not_null
```

### models/staging/stg_example__events.sql
```sql
with source as (
    select * from {{ source('example', 'events') }}
),

renamed as (
    select
        event_id,
        event_type,
        user_id,
        cast(event_timestamp as timestamp) as occurred_at,
        cast(_loaded_at as timestamp) as loaded_at
    from source
)

select * from renamed
```

### models/_schema.yml
```yaml
version: 2

models:
  - name: stg_example__events
    description: "Staged events — renamed columns, cast types, no business logic"
    columns:
      - name: event_id
        description: "Primary key"
        tests:
          - unique
          - not_null
      - name: event_type
        tests:
          - not_null
```

### .sqlfluff
```ini
[sqlfluff]
dialect = bigquery
templater = dbt
max_line_length = 120

[sqlfluff:rules:capitalisation.keywords]
capitalisation_policy = lower

[sqlfluff:rules:capitalisation.identifiers]
capitalisation_policy = lower

[sqlfluff:layout:type:comma]
line_position = trailing
```

### .gitignore
```
target/
dbt_packages/
logs/
profiles.yml
.env
```

### .github/workflows/ci.yml
```yaml
name: CI
on: [push, pull_request]

jobs:
  lint-and-test:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-python@v5
        with:
          python-version: "{{PYTHON_VERSION}}"
      - run: pip install dbt-bigquery sqlfluff sqlfluff-templater-dbt
      - run: dbt deps
      - run: sqlfluff lint models/
      - run: dbt compile
```

### README.md
```markdown
# {{PROJECT_NAME}}

## Setup
\`\`\`bash
pip install dbt-bigquery  # or dbt-snowflake, dbt-redshift, dbt-postgres
cp profiles.yml.example ~/.dbt/profiles.yml  # edit with your credentials
dbt deps
dbt debug  # verify connection
\`\`\`

## Commands
- `dbt run` — build all models
- `dbt run --select model_name` — build one model
- `dbt test` — run all tests
- `dbt compile` — compile SQL without running
- `sqlfluff lint models/` — lint SQL
- `sqlfluff fix models/ --force` — auto-fix SQL
- `dbt docs generate && dbt docs serve` — view docs
\`\`\`
```
