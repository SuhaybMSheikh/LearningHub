# Lesson quizzes

Open Admin → Manage Lessons / Topics. Each lesson's Quiz column shows **Add Quiz** until a quiz exists, then **Manage Quiz**, linking directly to that quiz. The former standalone Manage Quizzes interface has been removed; its URL redirects to the lesson list.

The quiz editor keeps the title and lesson selection together with 1–100 questions. Add, reorder or remove questions before saving. Manage Quiz loads the saved questions and correct answers for review/editing and provides a Delete quiz button. Existing quizzes keep their lesson association when edited.

Supported types:

- True / False: select the correct answer.
- Multiple choice: enter 2–6 distinct options, one per line, then choose the correct option. There is one correct option per question.
- Short answer: enter one expected answer. Student answers are matched ignoring letter case and surrounding spaces; synonyms and different internal spacing do not match automatically.

All questions carry equal marks. Scores remain percentages in the existing Submissions table. Quiz edits are saved atomically, and a version check rejects a student's submission if the quiz was edited or deleted after it was opened.

Deletion hides a quiz from the lesson and student quiz lists while retaining its questions and previous student results. The lesson returns to Add Quiz and can receive a replacement. A filtered unique index prevents multiple active quizzes for one lesson. Existing results are not recalculated after edits.

## Database setup

Run `Database/AddQuizQuestionTypes.sql` after the base schema. It is safe to rerun and has been applied locally. Teammates must run it against their own databases after pulling these changes. Existing questions default to TrueFalse and keep their original question-ID order. The migration stops if an existing lesson has multiple active quizzes rather than choosing one or deleting data.

## Verification

`Tests/Test-QuizEditor.ps1` tests authorization, Add Quiz / Manage Quiz links, mixed question creation, invalid-save preservation, editing/reordering, student scoring, deletion with result retention, replacement quizzes and the old-route redirect. Temporary test records are removed afterward. Browser checks cover dynamic multiple-choice options and adding questions. Run against local IIS Express using `-BaseUrl` if your port differs.
