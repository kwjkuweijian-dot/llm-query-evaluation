SELECT s.subject_name, cw.coursework_name, c.clo_code, COUNT(cc.criteria_id) AS total_criteria
FROM subject s, coursework cw, clo c, clo_criteria cc
WHERE s.subject_id = cw.subject_id
AND cw.coursework_id = c.coursework_id
AND c.clo_id = cc.clo_id
GROUP BY s.subject_name, cw.coursework_name, c.clo_id, c.clo_code
HAVING COUNT(cc.criteria_id) >= 2
AND c.clo_id IN (
    SELECT clo_id
    FROM clo_criteria
    GROUP BY clo_id
    HAVING COUNT(*) >= 2
);
