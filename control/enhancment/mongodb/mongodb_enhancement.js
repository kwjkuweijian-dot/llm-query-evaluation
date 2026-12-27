// -- Basic Level (Prompt 1 & 2)
// -- Prompt 1: Retrieve student records 
// -- Show all students enrolled in the database, including their student ID, full name, and intake programme. 
// -- MongoDB
db.student.find(
    {},
    {
        _id: 0,
        student_id: 1,
        full_name: 1,
        intake_program: 1
    }
).sort({ student_id: 1 });

// -- Prompt 2: Retrieve subjects by marking status
// -- Show all grade schemas with a minimum mark of 50 or above, including the grade character, minimum mark, maximum mark, and grade pointer, ordered by minimum mark from highest to lowest.
// -- MongoDB
db.grade_schema.find(
    { min_mark: { $gte: 50, $lte: 100 } },
    {
        _id: 0,
        grade_char: "$_id",
        min_mark: 1,
        max_mark: 1,
        pointer: 1
    }
).sort({ min_mark: -1 });

// -- Intermediate Level (Prompt 3 and 4)
// -- Prompt 3: Retrieve students enrolled in each subject 
// -- Show the student ID, student name, subject code, subject name, term, and academic year for all student enrollments.
// -- MongoDB
db.student.aggregate([
    {
        $lookup: {
            from: "student_subject",
            localField: "_id",
            foreignField: "student_id",
            as: "enrollments"
        }
    },
    { $unwind: "$enrollments" },
    {
        $lookup: {
            from: "subject",
            localField: "enrollments.subject_id",
            foreignField: "_id",
            as: "subject"
        }
    },
    { $unwind: "$subject" },
    {
        $project: {
            _id: 0,
            student_id: 1,
            full_name: 1,
            subject_code: "$subject.subject_code",
            subject_name: "$subject.subject_name",
            term: "$enrollments.term",
            year: "$enrollments.year"
        }
    },
    {
        $sort: {
            student_id: 1,
            subject_code: 1
        }
    }
]);

// -- Prompt 4: Count students enrolled in each subject
// -- Show each subject's code, subject name, and the total number of enrolled students, ordered from highest to lowest.
// -- MongoDB
db.subject.aggregate([
    {
        $lookup: {
            from: "student_subject",
            localField: "_id",
            foreignField: "subject_id",
            as: "enrollments"
        }
    },
    {
        $match: {
            "enrollments.student_id": { $exists: true }
        }
    },
    {
        $project: {
            _id: 0,
            subject_code: 1,
            subject_name: 1,
            total_students: { $size: "$enrollments" }
        }
    },
    {
        $sort: {
            total_students: -1
        }
    }
]);


// -- Advanced Level (Prompt 5 & 6)
// -- Prompt 5: Display CLO Criteria and counts 
// -- Show each subject name, coursework name, CLO code, and the total number of criteria mapped to each CLO. 
// -- Only display CLOs that are linked to at least two criteria.
// -- Mongodb
db.subject.aggregate([
    { $unwind: "$coursework" },
    { $unwind: "$coursework.clos" },
    {
        $addFields: {
            total_criteria: {
                $size: "$coursework.clos.criteria_ids"
            }
        }
    },
    {
        $match: {
            total_criteria: { $gte: 2 }
        }
    },
    {
        $project: {
            _id: 0,
            subject_name: 1,
            coursework_name: "$coursework.coursework_name",
            clo_code: "$coursework.clos.clo_code",
            total_criteria: 1
        }
    },
    {
        $sort: {
            subject_name: 1,
            clo_code: 1
        }
    }
]);

// -- Prompt 6: Display coursework and its related assessments
// -- Show each subject's name, coursework name, and the total number of assessments for coursework that have more than 1 assessment, ordered by subject name and coursework name in ascending order.
// -- MongoDB
db.subject.aggregate([
    { $unwind: "$coursework" },
    {
        $addFields: {
            total_assessments: {
                $size: {
                    $setUnion: ["$coursework.assessments.assessment_id", []]
                }
            }
        }
    },
    {
        $match: {
            total_assessments: { $gt: 1 }
        }
    },
    {
        $project: {
            _id: 0,
            subject_name: 1,
            coursework_name: "$coursework.coursework_name",
            total_assessments: 1
        }
    },
    {
        $sort: {
            subject_name: 1,
            coursework_name: 1
        }
    }
]);