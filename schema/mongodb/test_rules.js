// Rebuild the schema first, and again afterwards to clear this row.
const good = { _id: 1, mark: NumberDecimal("80"), total_marks: NumberDecimal("100"),
  student_subject_id: 1, criteria_id: 1, user_id: 1, created_at: new Date() };
db.student_mark.insertOne(good);

function mustFail(label, action) {
  try { action(); print("PROBLEM, accepted: " + label); }
  catch (e) { print("Rejected as expected: " + label); }
}
mustFail("duplicate mark", () => db.student_mark.insertOne({ ...good, _id: 2 }));
mustFail("mark above the maximum", () => db.student_mark.updateOne({ _id: 1 }, { $set: { mark: NumberDecimal("999") } }));
mustFail("negative mark", () => db.student_mark.updateOne({ _id: 1 }, { $set: { mark: NumberDecimal("-1") } }));
mustFail("unknown status", () => db.student_subject.insertOne({ _id: 1, student_id: 1, subject_id: 1,
  term: "Sep", year: 2026, status: "Paused", supervisors: [] }));
print("Marks stored: " + db.student_mark.countDocuments());
