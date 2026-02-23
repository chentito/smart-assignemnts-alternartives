# Assignment Query Alternatives - Technical Summary

## Goal
Display assigned + not assigned courses per filtered employee set, with strong performance and predictable scaling.

---

## Alternative 0 (Baseline Original Query)

### Approach
- Single `UNION ALL` query.
- Branch 1: assigned rows from `employee_course`.
- Branch 2: `employee CROSS JOIN course` + `NOT EXISTS` to infer not assigned.
- Repeats all employee filtering joins in both branches.

### Technical Characteristics
- Simpler to read initially, but heavier execution path.
- Greater optimizer work due to repeated join/filter logic.
- More risk of expensive plans as data grows.

### Explain Cost (JSON)
- Query cost: **10.29**
- Source: `queries/Alternative1/explain_original_after_indexes_raw.json`

---

## Alternative 1 (CTE + Reused Sets)

### Approach
- Uses CTEs to isolate:
  - selected 5 courses
  - eligible employees
  - assigned rows
  - assigned keys
- Final `UNION ALL` combines assigned + anti-join result (`LEFT JOIN ... IS NULL`).

### Technical Characteristics
- Better structure and maintainability than baseline.
- Reduced repeated logic vs original query.
- Still has CTE materialization/reuse overhead in MySQL 8.0.15.

### Explain Cost (JSON)
- Query cost: **9.17**
- Source: `queries/Alternative1/explain_not_assigned_prod_after_indexes_raw.json`

### Improvement vs Baseline
- Cost reduction: **~10.9%**

---

## Alternative 2 (Temp-Table Pipeline)

### Approach
- Multi-step pipeline with temporary tables:
  1. `tmp_selected_courses` (5 rows)
  2. `tmp_eligible_employees`
  3. `tmp_eligible_employees_2` (duplicate for second union branch to avoid MySQL temp reopen issue)
  4. `tmp_assigned_rows`
  5. `tmp_assigned_keys`
- Final select uses these compact temp tables to assemble assigned + not assigned result.

### Technical Characteristics
- Best optimizer behavior in current environment.
- Forces one-time filtering/materialization of heavy sets.
- Reduces repeated dependent-subquery work.
- Most operationally explicit/predictable for larger datasets.

### Explain Cost (JSON)
- Query cost: **6.95**
- Source: `queries/Alternative2/explain_temp_pipeline_raw.json`

### Improvement vs Baseline
- Cost reduction: **~32.5%**

### Improvement vs Alternative 1
- Cost reduction: **~24.2%**

---

## Alternative 3 (Projection Table / Materialized Assignment State)

### Approach
- Introduces a persistent projection table: `employee_course_projection`.
- Stores one latest assignment-state row per `(id_employee, id_course)` with UI-ready columns:
  - `computed_status`, `is_selectable`, `due_date`, `expiration_date`, `assignment_id`.
- Runtime query reads from projection table + employee filters + selected courses.
- `not_assigned` is resolved with `LEFT JOIN ... IS NULL` against projection table (no direct scan of `employee_course`).

### Technical Characteristics
- Shifts complexity from read-time to refresh-time (batch/incremental).
- Keeps read query simpler and stable when `employee_course` grows.
- Better long-term architecture for high-traffic grids and API latency predictability.
- Requires projection refresh strategy (cron/job + optional event-driven updates).

### Explain Cost (JSON)
- Query cost: **6.95**
- Source: `queries/Alternative3/explain_projection_query_raw.json`

### Improvement vs Baseline
- Cost reduction: **~32.5%**

### Improvement vs Alternative 1
- Cost reduction: **~24.2%**

### Difference vs Alternative 2
- Similar measured cost in this local dataset.
- Alternative 2 uses session temporary tables each request.
- Alternative 3 uses a persisted projection table and precompute/refresh workflow.

---

## Benchmark Snapshot

| Alternative | Main Pattern | Query Cost | Delta vs Baseline |
|---|---|---:|---:|
| Baseline (Alt 0) | Single UNION + CROSS JOIN + NOT EXISTS | 10.29 | 0% |
| Alternative 1 | CTE decomposition + anti-join | 9.17 | -10.9% |
| Alternative 2 | Temp-table pipeline + anti-join | 6.95 | -32.5% |
| Alternative 3 | Persistent projection table + anti-join | 6.95 | -32.5% |

> Cost values come from `EXPLAIN FORMAT=JSON` on the same local environment and filter set.

---

## Indexes Used

These indexes were introduced and validated:

- `company_supervisor_employee (id_company_supervisor, id_employee)`
- `employee_course (id_employee, id_course, status)`

Script:
- `queries/Alternative1/01_add_missing_indexes.sql`

---

## Setup / Run Steps

## 1) Start DB

```powershell
docker compose up -d --build
```

## 2) Apply indexes (once)

```powershell
Get-Content -Raw .\queries\Alternative1\01_add_missing_indexes.sql |
  docker exec -i smart-assignments-mysql mysql -N -B -uroot -proot
```

## 3) Alternative 1 - run explain

```powershell
Get-Content -Raw .\queries\Alternative1\explain_not_assigned_prod_after_indexes.sql |
  docker exec -i smart-assignments-mysql mysql -N -B -uroot -proot |
  Set-Content -Encoding UTF8 .\queries\Alternative1\explain_not_assigned_prod_after_indexes_raw.json
```

## 4) Alternative 2 - run explain

```powershell
Get-Content -Raw .\queries\Alternative2\explain_temp_pipeline.sql |
  docker exec -i smart-assignments-mysql mysql -N -B -uroot -proot |
  Set-Content -Encoding UTF8 .\queries\Alternative2\explain_temp_pipeline_raw.json
```

## 5) Alternative 2 - run data query

```powershell
Get-Content -Raw .\queries\Alternative2\run_temp_pipeline.sql |
  docker exec -i smart-assignments-mysql mysql -N -B -uroot -proot
```

## 6) Alternative 3 - create projection table (once)

```powershell
Get-Content -Raw .\queries\Alternative3\00_create_projection_table.sql |
  docker exec -i smart-assignments-mysql mysql -N -B -uroot -proot
```

## 7) Alternative 3 - refresh projection data

```powershell
Get-Content -Raw .\queries\Alternative3\01_refresh_projection_table.sql |
  docker exec -i smart-assignments-mysql mysql -N -B -uroot -proot
```

## 8) Alternative 3 - run explain

```powershell
Get-Content -Raw .\queries\Alternative3\explain_projection_query.sql |
  docker exec -i smart-assignments-mysql mysql -N -B -uroot -proot |
  Set-Content -Encoding UTF8 .\queries\Alternative3\explain_projection_query_raw.json
```

## 9) Alternative 3 - run data query

```powershell
Get-Content -Raw .\queries\Alternative3\run_projection_query.sql |
  docker exec -i smart-assignments-mysql mysql -N -B -uroot -proot
```

---

## Recommendation

For this requirement and current measurements, **Alternative 2 and Alternative 3** are tied on measured explain cost.

Choose **Alternative 2** if you want:
- Lowest estimated cost.
- Request-local computation without new persistent schema.

Choose **Alternative 3** if you want:
- A scalable read path for high traffic.
- Better long-term architecture with precomputed assignment state.
- More predictable query complexity as `employee_course` volume grows.

If minimizing operational complexity is more important than absolute performance, Alternative 1 remains a solid compromise.
