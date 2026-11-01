# LearningHub (ASP.NET Web Forms, C#)

LearningHub is the shared CT050-3-2-WAPP group project. It uses an ASP.NET Web Site project and SQL Server LocalDB.

## 1. How to open this in Visual Studio

Open `LearningHub.slnx` from the repository root in Visual Studio. The website project points to this folder, so pages added under `Public`, `Account`, `Students`, or `Admin` appear automatically. Build the solution, then start it with IIS Express. Build output goes to a sibling `LearningHub_PrecompiledWeb` folder so generated files are outside the website. `Students/Dashboard.aspx` is the student landing page.

## 2. Setting up the database

1. In **SQL Server Management Studio** (or Visual Studio's SQL Server Object Explorer), connect to your LocalDB/SQL Server instance.
2. Create a database named `WAPP_G4`.
3. Run `Database/CreateDatabase.sql` against it once. If the tables already exist, do not rerun this schema script.
4. If an older database still uses integer user IDs, complete `Database/MigrateUserIds.sql` before the feature migrations below.
5. Run these safe, repeatable feature migrations in order: `Database/AddPhase1MealTables.sql`, `Database/AddQuizQuestionTypes.sql`, `Database/AddLessonSections.sql`, `Database/AddLessonMediaFiles.sql`, `Database/AddLessonBlocks.sql`, `Database/AddEmailVerificationCodes.sql`, `Database/AddMealPlanItemNutrition.sql` (saved meal plans keep the nutrition values from the day they were saved), `Database/AddPasswordResetCodes.sql` ("Forgot password" codes), and finally `Database/AddDataIntegrityConstraints.sql` (database rules: no negative nutrition, scores 0-100, known roles, no duplicate category names, foods, enrolments or plan items).
6. Update the connection string in `Web.config` to point to your instance.
7. For local testing, run `Database/SeedTestAccounts.sql`. It inserts the accounts below without overwriting any existing accounts.
8. Run `Database/SeedPhase3Lessons.sql` after an Admin account exists to add four lesson categories and nine sample lessons. Re-running it preserves existing lesson edits.
9. Run `Database/SeedPhase4Quizzes.sql` after the lesson seed to add one quiz with three true/false questions for each sample lesson. Re-running it keeps existing edits and saved results.
10. Run `Database/SeedPhase5Foods.sql` to add seven food categories and 40 sample foods. It is safe to rerun; existing food edits are preserved.

| Role | Email | Password | Destination |
|---|---|---|---|
| Admin | admin.test@learninghub.local | AdminTest!2026 | `Admin/Dashboard.aspx` |
| Student | student.test@learninghub.local | StudentTest!2026 | `Students/Dashboard.aspx` |

Open `Account/Login.aspx` to sign in with either account. Registration at
`Account/Register.aspx` always creates a Student; there is no public admin registration.
The `Students` folder contains the student area; old Member database roles are treated as Student.
These accounts are for local testing only; remove them before publishing.
For existing databases with the original `admin@learninghub.local` placeholder,
run `Database/RepairOriginalAdmin.sql`. It repairs only the original ID 001
admin when its password hash is still literally `changeme`; its local test
password becomes `AdminTest!2026`. Already configured passwords are untouched.

`UserID` itself is a `VARCHAR(10)` primary key storing `001`, `002`, `003`,
etc.; there is no separate display-code column. SQL Server's `UserIdSequence`
allocates each new number with an increment of one, and the database default
pads it to at least three digits: `009 → 010`, `099 → 100`, `999 → 1000`.
Application sessions, models, and all user foreign keys use the same string IDs.
Use `ORDER BY CONVERT(INT, UserID)` when numeric ordering matters.
Deleted accounts or failed inserts can still leave gaps; existing accounts are not renumbered.

The initial test-account gap was corrected once using `Database/RepairUserIdGap.sql`:
the existing account `005` became `004`, its references were updated, and the
next ID was set to `005`. The authentication cookie name was changed to require
a fresh login after this correction. Do not rerun this one-time script or
automatically renumber accounts after deletions.

For an existing database, back it up and stop web traffic, then run:

```powershell
sqlcmd -S "(localdb)\MSSQLLocalDB" -E -b -v ApplyChanges=0 -i Database/MigrateUserIds.sql
sqlcmd -S "(localdb)\MSSQLLocalDB" -E -b -v ApplyChanges=1 -i Database/MigrateUserIds.sql
```

The first command validates and rolls back. The second preserves all account data,
converts the existing keys and their references, removes the former display-code
column, and initializes the next ID to the greatest existing number plus one.
Do not rerun `CreateDatabase.sql` on an existing database.

### Account implementation and testing

- Names are trimmed and limited to 2–100 characters; emails are validated, normalized and checked for duplicates.
- Passwords require 10–128 characters, uppercase and lowercase letters, a number and a symbol.
- Required fields, password confirmation and length limits are enforced on the server as well as in the browser.
- Passwords use PBKDF2-SHA256 with a random salt and 600,000 iterations. Existing SHA-256 hashes upgrade on successful login.
- New registrations must verify their email address before signing in. After verification, every sign-in requires only the account email and password.
- Verification codes expire after 10 minutes, are single-use, and are locked after five incorrect attempts. SQL Server stores a salted PBKDF2 hash rather than the six-digit code.
- Signed Forms Authentication cookies establish identity. Roles are refreshed from the database on every page request.
- All Admin and Students pages, plus Profile, are protected centrally in `Global.asax.cs`.
- Five failed sign-ins for the same IP/email trigger a short backoff (in-memory, cleared on application restart).
- Logout clears authentication and session data. Protected responses use no-store caching.
- Before public deployment, disable debug compilation, use HTTPS, set `requireSSL="true"` on both `forms` and `httpCookies`, and remove the local test accounts. Remote visitors do not see detailed errors.

### Gmail SMTP for localhost

The application sends through `smtp.gmail.com` on port 587 with TLS. Do not put a Gmail password in `Web.config`. Enable two-step verification on the sender account, create a Google App Password, and set these user environment variables:

```powershell
[Environment]::SetEnvironmentVariable('LEARNINGHUB_SMTP_USERNAME', 'your-address@gmail.com', 'User')
[Environment]::SetEnvironmentVariable('LEARNINGHUB_SMTP_APP_PASSWORD', 'your-16-character-app-password', 'User')
```

Restart Visual Studio or IIS Express after setting them. Each developer who sends real email must configure these variables on their own Windows account; the credentials are intentionally not stored in Git. The recipient can read the code on any device and enter it into the localhost site where registration is running, so there is no localhost link to open. Google documents the current App Password requirements at <https://support.google.com/accounts/answer/185833>.

When Gmail credentials are missing, a localhost request running with ASP.NET debug mode uses the local demo code configured by `EmailVerification:LocalDemoCode`. The verification page identifies local demo mode and displays `999999`. This is not a universal bypass: the application hashes it as the active code for that account, and the normal 10-minute expiry, five-attempt limit, and single-use rules still apply. The fallback is disabled for remote requests and when debug mode is off. Set `EmailVerification:AllowLocalDemoFallback` to `false` before deployment.

For automated tests, use a pickup folder instead of Gmail. Set these variables in the terminal before starting IIS Express:

```powershell
$env:LEARNINGHUB_EMAIL_DELIVERY_METHOD = 'PickupDirectory'
$env:LEARNINGHUB_EMAIL_PICKUP_DIRECTORY = Join-Path $PWD 'tmp\mail'
```

For this folder-based ASP.NET Web Site, start IIS Express:

```powershell
& 'C:\Program Files\IIS Express\iisexpress.exe' "/path:$PWD" /port:5088 /systray:false
```

Then visit `http://localhost:5088/Account/Login.aspx`. In a second PowerShell 7
terminal with the same pickup-directory variable, run `./Tests/Test-Authentication.ps1`. The tests use LocalDB and the two
seed accounts, and create then remove one uniquely named temporary student account.
Add `-ExistingAccountsOnly` to check logins and authorization without creating
accounts or consuming ID numbers.

## 3. Folder-to-owner map

| Folder | Owner | Contents |
|---|---|---|
| `/Public` | Member A | Homepage, Browse, Resource Detail, About |
| `/Account` | Member B | Register, Verify Email, Login, Forgot Password, Reset Password, Logout, Profile (name + password change) |
| `/Students` | Member C | Dashboard, Lesson Viewer, Quiz, Quiz Result, Meal Builder, My Meal Plans, Meal Plan Detail, Discussions, Post Detail |
| `/Admin` | Member D | Admin Dashboard, Manage Resources (+ Add Lesson, Add Quiz), Manage Food (+ Add Ingredient), Manage Categories, Manage Users, Manage Discussions |
| `/App_Code` | Shared | `DBHelper.cs` (DB access), `AuthHelper.cs` (owned by Member B), email/verification helpers |
| `Site.Master` / `Site.Master.cs` | Member A (build/style), all members (add their own nav links if needed) | Shared layout + role-based navigation |
| `/Content`, `/Scripts` | Member A (base), everyone adds their own page-specific bits | CSS/JS |
| `/Database` | Member D | Schema creation script and migrations |
| `/Docs` | Shared | Guides, project roadmap and screenshots (not served by the website) |

## 4. Current features

- Account registration, one-time email verification, password login, logout and role-based page protection work.
- Public Browse searches and filters lessons by category. Guests can read a preview; signed-in students can open the full lesson.
- Admin Manage Resources adds, edits, lists and deletes lesson categories and lessons. The add/edit handlers validate input on the server.
- The Student dashboard links to the lesson viewer, which reads full content from `LearningResources`.
- Admin adds, edits and deletes each lesson's quiz (true/false, multiple choice and short answer) from Manage Resources → Add/Manage Quiz.
- Students take quizzes from the lesson viewer or Quizzes page. Scores are saved as percentages in Submissions and can be reopened from My Quiz Results.
- Admin Manage Food adds, edits, lists and deletes food categories and food items. Foods used by saved plans can be edited but not deleted.
- The Student Meal Builder adds foods by serving, shows live totals against general FDA Daily Values, and saves plans. Saved plans keep the nutrition values from the day they were saved, and students can delete their own plans.
- Admin and Student dashboards show live counts. Students can mark lessons complete and view recent plans and quiz scores.
- My Profile lets a signed-in user update their name and change their password (the email cannot be changed). The Student dashboard summarizes their lessons, quizzes and plans.
- Students can post and reply in lesson discussions. Admins can moderate posts and replies and manage user roles.

The current project calls the roadmap's Lessons table `LearningResources`, LessonCategories `Categories`, and ManageLessons page `ManageResources.aspx`.
The roadmap names Quizzes and QuizSubmissions; this project uses Assessments and Submissions.
Phase 5 sample nutrition values are per 100 g from the USDA FoodData Central SR Legacy April 2018 dataset (each source FDC ID is in the seed script): https://fdc.nal.usda.gov/download-datasets/. The comparison values come from the FDA: https://www.fda.gov/food/nutrition-facts-label/daily-value-nutrition-and-supplement-facts-labels. The 2,000 kcal reference is a general guide and individual needs vary.

## 5. Phase 7 review and report prep

See [Docs/Phase7-Review.md](Docs/Phase7-Review.md) for the integration checks, report draft and screenshot checklist.
