USE smart_assignments;

CREATE TABLE IF NOT EXISTS employee_course_projection (
  id_employee INT NOT NULL,
  id_course INT NOT NULL,
  assignment_id INT NOT NULL,
  status CHAR(1) NOT NULL,
  due_date DATETIME NULL,
  expiration_date DATE NULL,
  computed_status VARCHAR(20) NOT NULL,
  is_selectable TINYINT(1) NOT NULL,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (id_employee, id_course),
  KEY idx_ecp_course (id_course),
  KEY idx_ecp_status (status),
  KEY idx_ecp_computed_status (computed_status)
) ENGINE=InnoDB;
