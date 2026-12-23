-- Works in MySQL and PostgreSQL. Rebuild the schema first, and again afterwards to clear these rows.
INSERT INTO app_user (user_id, name, email, password) VALUES (1, 'Test Staff', 'staff@example.edu', 'x');
INSERT INTO student VALUES (1, '20000001', 'Test Student', 'Computer Science');
INSERT INTO subject (subject_id, subject_code, subject_name) VALUES (1, 'SUB001', 'Test Subject');
INSERT INTO assessment (assessment_id, assessment_name, subject_id) VALUES (1, 'Report', 1);
INSERT INTO criteria VALUES (1, 'Analysis', 100, 1);
INSERT INTO student_subject (student_subject_id, student_id, subject_id, term, year) VALUES (1, 1, 1, 'Sep', 2026);
INSERT INTO student_mark (student_mark_id, mark, student_subject_id, criteria_id, user_id) VALUES (1, 80, 1, 1, 1);

-- The next four must each give an error
INSERT INTO student_mark (student_mark_id, mark, student_subject_id, criteria_id, user_id) VALUES (2, 70, 1, 1, 1);
UPDATE student_mark SET mark = 999 WHERE student_mark_id = 1;
UPDATE student_mark SET mark = -1 WHERE student_mark_id = 1;
INSERT INTO student_mark (student_mark_id, mark, student_subject_id, criteria_id, user_id) VALUES (3, 50, 999, 1, 1);

-- Must show one row with a mark of 80.00
SELECT student_mark_id, mark FROM student_mark;
