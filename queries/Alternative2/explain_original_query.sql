USE smart_assignments;

SET @company_id = 1;
SET @course_1 = 101;
SET @course_2 = 102;
SET @course_3 = 103;
SET @course_4 = 104;
SET @course_5 = 105;

EXPLAIN FORMAT=JSON
SELECT * FROM (
    SELECT
        e.ID_employee,
        e.first_name,
        e.last_name,
        c.id_course,
        c.title AS course_title,
        CASE
            WHEN ec.status = 'A' AND ec.date_to_finish < CURDATE() THEN 'overdue'
            WHEN ec.status = 'A' AND ec.date_to_finish >= CURDATE() THEN 'pending'
            WHEN ec.status = 'C' THEN 'completed'
            WHEN ec.status = 'E' THEN 'expired'
            WHEN ec.status = 'F' THEN 'future'
        END AS computed_status,
        CASE WHEN ec.status = 'C' THEN 0 ELSE 1 END AS is_selectable,
        ec.id AS assignment_id,
        ec.date_to_finish AS due_date,
        ec.expiration_date
    FROM employee_course ec
    INNER JOIN employee e ON e.ID_employee = ec.id_employee
    INNER JOIN course c ON c.id_course = ec.id_course
    INNER JOIN location_employee le ON le.id_employee = e.ID_employee
    INNER JOIN employee_department ed ON ed.id_employee = e.ID_employee
    INNER JOIN position p ON p.id_position = e.id_position
    INNER JOIN user u ON u.id_employee = e.ID_employee
    INNER JOIN company_supervisor_employee cse ON cse.id_employee = e.ID_employee
    INNER JOIN group_location gl ON gl.id_location = le.id_location
    WHERE
        ec.status IN ('A', 'C', 'E', 'F')
        AND c.id_course IN (@course_1, @course_2, @course_3, @course_4, @course_5)
        AND e.id_company = @company_id
        AND e.id_employee_status = 3
        AND le.id_location IN (8460, 17801)
        AND ed.id_department IN (25024, 15902)
        AND e.id_position IN (1078288, 12250, 12237)
        AND p.clinical IN (0, 1)
        AND u.dashboard_type IN ('E', 'S')
        AND cse.id_company_supervisor IN (83604)
        AND gl.id_group IN (5770)
        AND e.date_admission BETWEEN '2024-01-01' AND '2026-01-01'
        AND ec.date_assigned BETWEEN '2025-01-01' AND '2026-01-01'

    UNION ALL

    SELECT
        e.ID_employee,
        e.first_name,
        e.last_name,
        c.id_course,
        c.title AS course_title,
        'not_assigned' AS computed_status,
        1 AS is_selectable,
        NULL AS assignment_id,
        NULL AS due_date,
        NULL AS expiration_date
    FROM employee e
    CROSS JOIN course c
    INNER JOIN location_employee le ON le.id_employee = e.ID_employee
    INNER JOIN employee_department ed ON ed.id_employee = e.ID_employee
    INNER JOIN position p ON p.id_position = e.id_position
    INNER JOIN user u ON u.id_employee = e.ID_employee
    INNER JOIN company_supervisor_employee cse ON cse.id_employee = e.ID_employee
    INNER JOIN group_location gl ON gl.id_location = le.id_location
    WHERE
        c.id_course IN (@course_1, @course_2, @course_3, @course_4, @course_5)
        AND e.id_company = @company_id
        AND e.id_employee_status = 3
        AND NOT EXISTS (
            SELECT 1 FROM employee_course ec
            WHERE ec.id_employee = e.ID_employee
              AND ec.id_course = c.id_course
              AND ec.status IN ('A', 'C', 'E', 'F')
        )
        AND le.id_location IN (8460, 17801)
        AND ed.id_department IN (25024, 15902)
        AND e.id_position IN (1078288, 12250, 12237)
        AND p.clinical IN (0, 1)
        AND u.dashboard_type IN ('E', 'S')
        AND cse.id_company_supervisor IN (83604)
        AND gl.id_group IN (5770)
        AND e.date_admission BETWEEN '2024-01-01' AND '2026-01-01'

   ) AS smart_assign_grid
ORDER BY last_name ASC, first_name ASC, course_title ASC
LIMIT 100 OFFSET 0;
