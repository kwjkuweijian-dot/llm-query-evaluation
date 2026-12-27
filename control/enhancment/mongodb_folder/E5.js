db.subject.aggregate([
    { $unwind: "$coursework" },
    { $unwind: "$coursework.clos" },
    { $unwind: "$coursework.clos.criteria_ids" },
    {
        $group: {
            _id: {
                subject_name: "$subject_name",
                coursework_name: "$coursework.coursework_name",
                clo_id: "$coursework.clos.clo_id",
                clo_code: "$coursework.clos.clo_code"
            },
            total_criteria: { $sum: 1 }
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
            subject_name: "$_id.subject_name",
            coursework_name: "$_id.coursework_name",
            clo_code: "$_id.clo_code",
            total_criteria: 1
        }
    }
]);
