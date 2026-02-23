USE smart_assignments;

-- Add composite index for supervisor filtering + employee join
SET @idx_exists := (
  SELECT COUNT(1)
  FROM information_schema.statistics
  WHERE table_schema = DATABASE()
    AND table_name = 'company_supervisor_employee'
    AND index_name = 'idx_cse_supervisor_employee'
);
SET @sql := IF(
  @idx_exists = 0,
  'CREATE INDEX idx_cse_supervisor_employee ON company_supervisor_employee (id_company_supervisor, id_employee)',
  'SELECT "idx_cse_supervisor_employee already exists"'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;

-- Add composite index for anti-join lookup on assignments
SET @idx_exists := (
  SELECT COUNT(1)
  FROM information_schema.statistics
  WHERE table_schema = DATABASE()
    AND table_name = 'employee_course'
    AND index_name = 'idx_ec_employee_course_status'
);
SET @sql := IF(
  @idx_exists = 0,
  'CREATE INDEX idx_ec_employee_course_status ON employee_course (id_employee, id_course, status)',
  'SELECT "idx_ec_employee_course_status already exists"'
);
PREPARE stmt FROM @sql;
EXECUTE stmt;
DEALLOCATE PREPARE stmt;
