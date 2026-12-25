SELECT s.subject_code,
  COUNT(CASE WHEN e.status = 'Active'    THEN 1 END) AS active,
  COUNT(CASE WHEN e.status = 'Completed' THEN 1 END) AS completed,
  COUNT(CASE WHEN e.status = 'Dropped'   THEN 1 END) AS dropped,
  COUNT(CASE WHEN e.status = 'Failed'    THEN 1 END) AS failed
FROM subject s
LEFT JOIN student_subject e ON e.subject_id = s.subject_id
GROUP BY s.subject_id, s.subject_code;
