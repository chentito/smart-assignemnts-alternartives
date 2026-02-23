USE smart_assignments;

TRUNCATE TABLE employee_course_projection;

INSERT INTO employee_course_projection (
  id_employee,
  id_course,
  assignment_id,
  status,
  due_date,
  expiration_date,
  computed_status,
  is_selectable
)
SELECT
  t.id_employee,
  t.id_course,
  t.assignment_id,
  t.status,
  t.due_date,
  t.expiration_date,
  CASE
    WHEN t.status = 'A' AND t.due_date < CURDATE() THEN 'overdue'
    WHEN t.status = 'A' AND t.due_date >= CURDATE() THEN 'pending'
    WHEN t.status = 'C' THEN 'completed'
    WHEN t.status = 'E' THEN 'expired'
    WHEN t.status = 'F' THEN 'future'
    ELSE 'pending'
  END AS computed_status,
  CASE WHEN t.status = 'C' THEN 0 ELSE 1 END AS is_selectable
FROM (
  SELECT
    ec.id_employee,
    ec.id_course,
    ec.id AS assignment_id,
    ec.status,
    ec.date_to_finish AS due_date,
    ec.expiration_date,
    ROW_NUMBER() OVER (
      PARTITION BY ec.id_employee, ec.id_course
      ORDER BY ec.id DESC
    ) AS rn
  FROM employee_course ec
  WHERE ec.status IN ('A', 'C', 'E', 'F')
) t
WHERE t.rn = 1;
