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
