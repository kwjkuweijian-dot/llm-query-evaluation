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
