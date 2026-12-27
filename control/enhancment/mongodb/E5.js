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
