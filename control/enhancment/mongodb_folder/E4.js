db.subject.aggregate([
    {
        $lookup: {
            from: "student_subject",
            localField: "_id",
            foreignField: "subject_id",
            as: "enrollments"
        }
    },
    { $unwind: "$enrollments" },
    {
        $group: {
            _id: {
                subject_id: "$_id",
                subject_code: "$subject_code",
                subject_name: "$subject_name"
            },
            total_enrolled_student: { $sum: 1 }
        }
    },
    {
        $project: {
            _id: 0,
            subject_code: "$_id.subject_code",
            subject_name: "$_id.subject_name",
            total_enrolled_student: 1
        }
    },
    { $sort: { total_enrolled_student: -1 } }
]);
