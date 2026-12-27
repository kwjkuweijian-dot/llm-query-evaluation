db.student.find(
    {},
    {
        _id: 0,
        student_id: 1,
        full_name: 1,
        intake_program: 1
    }
).sort({ student_id: 1 });
