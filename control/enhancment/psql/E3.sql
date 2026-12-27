SELECT s.subject_code,
  (SELECT COUNT(*) FROM student_subject e WHERE e.subject_id = s.subject_id AND e.status = 'Active')    AS active,
  (SELECT COUNT(*) FROM student_subject e WHERE e.subject_id = s.subject_id AND e.status = 'Completed') AS completed,
  (SELECT COUNT(*) FROM student_subject e WHERE e.subject_id = s.subject_id AND e.status = 'Dropped')   AS dropped,
  (SELECT COUNT(*) FROM student_subject e WHERE e.subject_id = s.subject_id AND e.status = 'Failed')    AS failed
FROM subject s;
