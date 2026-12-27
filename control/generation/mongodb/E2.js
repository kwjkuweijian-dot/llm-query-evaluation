db.grade_schema.aggregate([
    { $match: { min_mark: { $gte: 50 } } },
    { $sort: { min_mark: -1 } },
    {
        $project: {
            _id: 0,
            grade_char: "$_id",
            min_mark: 1,
            max_mark: 1,
            pointer: 1
        }
    }
]);
