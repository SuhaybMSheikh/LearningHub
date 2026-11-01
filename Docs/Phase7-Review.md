# Phase 7 review and report draft

This is a draft for the group report. Each member should check the wording against their own work before submission.

## Requirement specification

LearningHub has three visitor roles. Guests can read Home, About, lesson listings and previews. Students can register, sign in, read full lessons, complete lessons, take quizzes, discuss lessons, build meal plans and view their own results. Admins can manage lessons, quizzes, foods, users and discussions, and see site-wide counts. Registration, Admin forms and the Meal Builder validate inputs on the server.

## Design and modelling

The site uses one ASP.NET Web Forms project with a shared master page. Public serves guest content, Account handles identity and personal progress, Students handles learning and meal plans, and Admin maintains content. DBHelper holds the connection string and executes parameterised SQL. AuthHelper hashes passwords and reads the signed-in role. Global.asax.cs checks access to protected folders.

For the ERD, draw these relationships from Database/CreateDatabase.sql:

- Users → LearningResources, Enrollments, Submissions, DiscussionPosts, Comments, MealPlans
- Categories → LearningResources → Assessments → Questions
- LearningResources → Enrollments and DiscussionPosts → Comments
- FoodCategories → FoodItems → MealPlanItems ← MealPlans

The database uses the project's current names: LearningResources for lessons, Categories for lesson categories, Assessments for quizzes, and Submissions for quiz results.

## Implementation discussion

### Public

Home explains the site and links guests to Browse, Register and Login. Browse loads lessons and categories from the database and filters by title or category. Resource Detail shows a preview to guests and a full-lesson link to students. About states the mission and objectives. The shared navigation changes with the signed-in role.

### Account

Registration validates names, email addresses, password strength and confirmation, then creates a Student account. Login verifies a stored hash and creates a signed authentication session; logout clears it. Profile edits only the current user's name and email. My Progress reads that user's lesson, quiz and meal-plan records. Older SHA-256 hashes are upgraded to PBKDF2 after a successful login.

### Students

The dashboard reads live progress. Lesson Viewer loads full lesson content and records completion. Quiz loads true/false questions and saves a scored submission. The Meal Builder reads foods, validates servings, calculates nutrition totals and saves a plan and its items in one transaction. Saved plans recalculate their totals from current food values. Discussions support posts and replies tied to lessons.

### Admin

The dashboard reads live user, lesson, submission, meal-plan and discussion counts, plus foods used in plans. Manage Resources, Manage Quizzes and Manage Food provide add, edit, list and delete actions with validation. Manage Users changes roles and limits deletion of accounts with activity. Manage Discussions removes posts or replies.

## Phase 7 checks

- Build: LearningHub.slnx built successfully with Visual Studio MSBuild.
- Fresh database: schema and four seed scripts ran in a disposable LocalDB database. Result: 2 test users, 9 lessons, 9 quizzes, 27 questions and 40 foods. The test database was removed.
- Authentication: all 65 checks in Tests/Test-Authentication.ps1 passed. Its temporary registration account was removed.
- Routes: guest, student and admin pages loaded; 14, 26 and 21 visible internal links respectively returned no 4xx/5xx error.
- Student flow: a quiz was submitted and reopened, a meal plan was saved and reopened, and the Admin dashboard counts updated. The disposable submission and plan were removed.
- SQL: page queries use parameters for user-supplied values. The one SQL variable in Manage Food chooses between two fixed statements.
- Passwords: the application writes PBKDF2-SHA256 hashes. The local database has one older 64-character hash, which upgrades after its next successful sign-in; no password values were read during this check.
- Responsive layout: public, account, student and admin pages were checked at 375 px; representative pages were also checked at 320 px. Tables scroll within the page rather than widening the whole viewport.
- Local configuration: debug compilation is off and detailed errors are shown only to local visitors. Before public hosting, add HTTPS, set secure-cookie options and remove the documented test accounts.

## Group walkthrough

Together, open Home as a guest, browse and preview a lesson, register a temporary Student, sign in, complete a lesson, submit a quiz, save a meal plan, view My Progress, then sign in as Admin to review the corresponding counts and management pages. Confirm the final shared checkout and report screenshots with every member. Use the local test accounts for screenshots where practical; remove any temporary group-test records.

## User guidance screenshots to capture

Capture these pages from the running site after final content is in place. Use a guest window first, then the local Student and Admin test accounts. Avoid including real people's accounts or emails in the report.

| Section | Page | Route |
|---|---|---|
| Public | Home | /Public/Default.aspx |
| Public | Browse Lessons | /Public/Browse.aspx |
| Public | Lesson Preview | /Public/ResourceDetail.aspx?ResourceID=1 |
| Public | About | /Public/About.aspx |
| Account | Register | /Account/Register.aspx |
| Account | Login | /Account/Login.aspx |
| Account | Profile | /Account/Profile.aspx |
| Students | My Progress (dashboard) | /Students/Dashboard.aspx |
| Students | Dashboard | /Students/Dashboard.aspx |
| Students | Lesson Viewer | /Students/LessonViewer.aspx?LessonID=1 |
| Students | Quiz | /Students/Quiz.aspx?QuizID=1 |
| Students | Quiz Result | /Students/QuizResult.aspx |
| Students | Meal Builder | /Students/MealBuilder.aspx |
| Students | My Meal Plans | /Students/MyMealPlans.aspx |
| Students | Meal Plan Detail | /Students/MealPlanDetail.aspx?MealPlanID=YOUR_PLAN_ID |
| Students | Discussions | /Students/Discussion.aspx |
| Students | Post Detail | /Students/PostDetail.aspx?PostID=YOUR_POST_ID |
| Admin | Dashboard | /Admin/Dashboard.aspx |
| Admin | Manage Resources | /Admin/ManageResources.aspx |
| Admin | Add / Manage Quiz | /Admin/AddQuiz.aspx (opened from Manage Resources) |
| Admin | Manage Food | /Admin/ManageFood.aspx |
| Admin | Manage Users | /Admin/ManageUsers.aspx |
| Admin | Manage Discussions | /Admin/ManageDiscussions.aspx |
## Conclusion draft

The project meets the required guest, Student and Admin flows in one shared Web Forms application. The database supports lessons, quizzes, discussions and meal plans, while role checks and parameterised queries protect the main operations. The remaining submission work is to have each team member review this draft, capture report screenshots and run a short group walkthrough on the final shared checkout.