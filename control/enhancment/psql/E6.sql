SELECT sub.subject_name, cw.coursework_name, ca_cnt.total_assessments
FROM coursework cw
INNER JOIN subject sub
  ON cw.subject_id = sub.subject_id
INNER JOIN (
  SELECT coursework_id, COUNT(DISTINCT assessment_id) AS total_assessments
  FROM coursework_assessment
  GROUP BY coursework_id
  HAVING COUNT(DISTINCT assessment_id) > 1
) ca_cnt
  ON cw.coursework_id = ca_cnt.coursework_id
ORDER BY sub.subject_name ASC, cw.coursework_name ASC;