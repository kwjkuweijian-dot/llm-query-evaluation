SELECT s.subject_name, cw.coursework_name, c.clo_code, COUNT(cc.criteria_id) AS total_criteria 
FROM subject s 
JOIN coursework cw ON s.subject_id = cw.subject_id 
JOIN clo c ON cw.coursework_id = c.coursework_id 
JOIN clo_criteria cc ON c.clo_id = cc.clo_id 
WHERE c.clo_id IN ( 
    SELECT clo_id 
    FROM clo_criteria 
    GROUP BY clo_id 
    HAVING COUNT(criteria_id) >= 2 
) 
GROUP BY s.subject_name, cw.coursework_name, c.clo_code 
HAVING COUNT(cc.criteria_id) >= 2 
ORDER BY s.subject_name, c.clo_code; 
