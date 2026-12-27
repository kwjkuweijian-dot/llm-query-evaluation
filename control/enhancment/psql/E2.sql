SELECT DISTINCT grade_char, min_mark, max_mark, pointer
FROM grade_schema
WHERE min_mark >= 50 AND min_mark <= 100
ORDER BY min_mark DESC;
