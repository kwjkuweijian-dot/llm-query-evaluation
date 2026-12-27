SELECT sub.subject_name, cw.coursework_name, COUNT(a.assessment_id) AS total_num_assessments
FROM subject sub, coursework cw, coursework_assessment ca, assessment a
WHERE sub.subject_id = cw.subject_id
AND cw.coursework_id = ca.coursework_id
AND ca.assessment_id = a.assessment_id
GROUP BY sub.subject_name, cw.coursework_name
HAVING COUNT(a.assessment_id) > 1
ORDER BY sub.subject_name ASC, cw.coursework_name ASC;
