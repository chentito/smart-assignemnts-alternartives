USE smart_assignments;

SET @company_id = 1;
SET @course_1 = 101;
SET @course_2 = 102;
SET @course_3 = 103;
SET @course_4 = 104;
SET @course_5 = 105;

EXPLAIN FORMAT=JSON
WITH selected_courses AS (
    SELECT @course_1 AS id_course
    UNION ALL SELECT @course_2
    UNION ALL SELECT @course_3
    UNION ALL SELECT @course_4
    UNION ALL SELECT @course_5
),
eligible_employees AS (
    SELECT
        e.ID_employee,
        e.first_name,
        e.last_name
    FROM employee e
    WHERE e.id_company = @company_id
      AND e.id_employee_status = 3
      AND e.id_position IN (1078288, 12250, 12237)
      AND e.date_admission BETWEEN '2024-01-01' AND '2026-01-01'
      AND EXISTS (
          SELECT 1
          FROM location_employee le
          WHERE le.id_employee = e.ID_employee
            AND le.id_location IN (8460, 17801)
      )
      AND EXISTS (
          SELECT 1
          FROM employee_department ed
          WHERE ed.id_employee = e.ID_employee
            AND ed.id_department IN (25024, 15902)
      )
      AND EXISTS (
          SELECT 1
          FROM position p
          WHERE p.id_position = e.id_position
            AND p.clinical IN (0, 1)
      )
      AND EXISTS (
          SELECT 1
          FROM user u
          WHERE u.id_employee = e.ID_employee
            AND u.dashboard_type IN ('E', 'S')
      )
      AND EXISTS (
          SELECT 1
          FROM company_supervisor_employee cse
          WHERE cse.id_employee = e.ID_employee
            AND cse.id_company_supervisor IN (83604)
      )
      AND EXISTS (
          SELECT 1
          FROM location_employee le2
          JOIN group_location gl
            ON gl.id_location = le2.id_location
          WHERE le2.id_employee = e.ID_employee
            AND gl.id_group IN (5770)
      )
),
assigned_rows AS (
    SELECT
        ec.id,
        ec.id_employee,
        ec.id_course,
        ec.status,
        ec.date_to_finish,
        ec.expiration_date
    FROM employee_course ec
    JOIN eligible_employees ee
      ON ee.ID_employee = ec.id_employee
    JOIN selected_courses sc
      ON sc.id_course = ec.id_course
    WHERE ec.status IN ('A', 'C', 'E', 'F')
      AND ec.date_assigned BETWEEN '2025-01-01' AND '2026-01-01'
),
assigned_keys AS (
    SELECT DISTINCT
        ec.id_employee,
        ec.id_course
    FROM employee_course ec
    JOIN eligible_employees ee
      ON ee.ID_employee = ec.id_employee
    JOIN selected_courses sc
      ON sc.id_course = ec.id_course
    WHERE ec.status IN ('A', 'C', 'E', 'F')
)
SELECT
    smart_assign_grid.ID_employee,
    smart_assign_grid.first_name,
    smart_assign_grid.last_name,
    smart_assign_grid.id_course,
    smart_assign_grid.course_title,
    smart_assign_grid.computed_status,
    smart_assign_grid.is_selectable,
    smart_assign_grid.assignment_id,
    smart_assign_grid.due_date,
    smart_assign_grid.expiration_date
FROM (
    SELECT
        ee.ID_employee,
        ee.first_name,
        ee.last_name,
        c.id_course,
        c.title AS course_title,
        CASE
            WHEN ar.status = 'A' AND ar.date_to_finish < CURDATE() THEN 'overdue'
            WHEN ar.status = 'A' AND ar.date_to_finish >= CURDATE() THEN 'pending'
            WHEN ar.status = 'C' THEN 'completed'
            WHEN ar.status = 'E' THEN 'expired'
            WHEN ar.status = 'F' THEN 'future'
        END AS computed_status,
        CASE WHEN ar.status = 'C' THEN 0 ELSE 1 END AS is_selectable,
        ar.id AS assignment_id,
        ar.date_to_finish AS due_date,
        ar.expiration_date
    FROM assigned_rows ar
    JOIN eligible_employees ee
      ON ee.ID_employee = ar.id_employee
    JOIN course c
      ON c.id_course = ar.id_course

    UNION ALL

    SELECT
        ee.ID_employee,
        ee.first_name,
        ee.last_name,
        c.id_course,
        c.title AS course_title,
        'not_assigned' AS computed_status,
        1 AS is_selectable,
        NULL AS assignment_id,
        NULL AS due_date,
        NULL AS expiration_date
    FROM eligible_employees ee
    JOIN selected_courses sc
      ON 1 = 1
    JOIN course c
      ON c.id_course = sc.id_course
    LEFT JOIN assigned_keys ak
      ON ak.id_employee = ee.ID_employee
     AND ak.id_course = sc.id_course
    WHERE ak.id_employee IS NULL
) AS smart_assign_grid
ORDER BY smart_assign_grid.last_name ASC,
         smart_assign_grid.first_name ASC,
         smart_assign_grid.course_title ASC
LIMIT 100 OFFSET 0;
