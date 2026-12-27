SELECT grade_char, min_mark, max_mark, pointer
FROM grade_schema
WHERE min_mark >= 50
ORDER BY min_mark DESC;
