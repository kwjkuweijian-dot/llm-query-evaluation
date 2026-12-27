db.subject.aggregate([
    { $unwind: "$coursework" },
    { $unwind: "$coursework.assessments" },
    {
        $group: {
            _id: {
                subject_name: "$subject_name",
                coursework_name: "$coursework.coursework_name"
            },
            total_num_assessments: { $sum: 1 }
        }
    },
    {
        $match: {
            total_num_assessments: { $gt: 1 }
        }
    },
    {
        $project: {
            _id: 0,
            subject_name: "$_id.subject_name",
            coursework_name: "$_id.coursework_name",
            total_num_assessments: 1
        }
    },
    {
        $sort: {
            subject_name: 1,
            coursework_name: 1
        }
    }
]);
