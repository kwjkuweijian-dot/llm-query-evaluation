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
