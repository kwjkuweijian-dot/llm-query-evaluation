WITH totals AS (
  SELECT ss.subject_id, ss.student_subject_id, SUM(sm.mark) AS total
  FROM student_subject ss JOIN student_mark sm ON sm.student_subject_id = ss.student_subject_id
  GROUP BY ss.subject_id, ss.student_subject_id
)
SELECT t.subject_id, t.student_subject_id, t.total,
       1 + (SELECT COUNT(*) FROM totals o WHERE o.subject_id = t.subject_id AND o.total > t.total) AS position
FROM totals t;
