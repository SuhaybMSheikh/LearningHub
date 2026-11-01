# QA Running Log — NutriLearn / LearningHub

Audit started 2026-10-31. Source code is read-only; only `/qa-tests/*` and `TEST_REPORT.md` are created by QA.

## Phase 0 — Discover and build

### Environment facts (EXECUTED)
- Real project root: `C:\Suhayb PC\Bachelor's Year 2\Semester 2\Web Applications\LearningHub` (git repo, clean tree, HEAD `77d3113 Virtual Builder Sandwich`).
  `C:\Users\suhay\source\repos\LearningHub` only holds the `.slnx` + VS `.vs` config whose IIS Express site points at the real root.
- Project type: ASP.NET **Web Site** (no .csproj; `LearningHub.slnx` `Type="Website"`), .NET Framework 4.8, `CodeFile=` code-behind compiled at runtime.
- Tools present: sqlcmd 17, curl, IIS Express, aspnet_compiler 4.0.30319, VS 18 MSBuild, dotnet. **No PowerShell 7** (the repo's `Tests/*.ps1` say they need it — not run).
- LocalDB `MSSQLLocalDB` 15.0 running; DB `WAPP_G4` present.
- User's VS IIS Express already serving the site on `http://localhost:64295`.
- **Real Gmail SMTP credentials are set** as user env vars (`LEARNINGHUB_SMTP_USERNAME=introtoai82@gmail.com`, app password set).
  Registering on the VS instance would send real email → QA uses its **own** IIS Express on `http://localhost:5088` (PID logged in `%TEMP%\qa\iis.pid`)
  with `LEARNINGHUB_EMAIL_DELIVERY_METHOD=PickupDirectory`, mail written to `%TEMP%\qa\mail` (the README's documented test mode). Nothing is sent externally.

### Build (EXECUTED)
`aspnet_compiler -v /LearningHubQA -p <root> -errorstack` (in-place; output only to Temporary ASP.NET Files) → **exit 0, 0 errors, 0 warnings**.

### Run (EXECUTED)
- QA IIS Express on :5088 → `GET /Public/Default.aspx` 200.
- Login smoke test: `tp078889@mail.apu.edu.my` → 302 `/Students/Dashboard.aspx` (Student nav); `admin@learninghub.local` → 302 `/Admin/Dashboard.aspx` (Admin nav).

### File inventory
- Pages (31 .aspx): Public 4 (About, Browse, Default, ResourceDetail); Account 6 (Login, Logout, MyEnrollments, Profile, Register, VerifyEmail);
  Students 11 (Assessment, AssessmentResult, Dashboard, Discussion, LessonViewer, MealBuilder, MealPlanDetail, MyMealPlans, PostDetail, Quiz, QuizResult);
  Admin 10 (AddIngredient, AddLesson, AddQuiz, Dashboard, DiscussionDetail, ManageDiscussions, ManageFood, ManageQuizzes, ManageResources, ManageUsers).
- Other endpoints: `LessonMedia.ashx`, `Site.Master`, `Global.asax`.
- App_Code: AuthHelper, DBHelper, EmailSender, EmailVerificationService, LessonMediaStorage, LoginThrottle, Models/* (9 POCOs).
- Database scripts: 16 (.sql). Config: Web.config only. Scripts: 7 JS. Content: 6 CSS + images.
- Non-app folders: `Claude outputs/` (screenshots), `Docs/`, `Tests/` (PS7 scripts), `PROJECT_ROADMAP.txt`.
- Folder is `/Students` (plural), not `/Student`. "Manage Lessons" = `Admin/ManageResources.aspx` (+ `AddLesson.aspx`). Quizzes = `Assessments` table.

### How auth / session / DB work
- **Identity**: Forms Authentication cookie `.LearningHub.Auth.IdRevision2` (signed+encrypted, HttpOnly, SameSite=Lax, 30-min, non-persistent), name = UserID (`"002"`).
- **Session**: InProc, 30 min. `AuthHelper.LogIn` clears session, stores UserID/FullName/Role, sets auth cookie. `IsLoggedIn` = auth cookie AND `Session["UserID"]`.
- **Central guard** `Global.asax.cs Application_PreRequestHandlerExecute` (runs for every Page request incl. postbacks):
  re-reads FullName/Role/IsEmailVerified from DB each request; `~/Admin/*` requires Admin; `~/Students/*` requires login and bounces Admins to Admin dashboard;
  `Account/Profile.aspx` + `Account/MyEnrollments.aspx` require login; sets no-store cache headers on protected pages; sets `ViewStateUserKey = SessionID` (anti-CSRF).
  Non-Page handlers are skipped → `LessonMedia.ashx` does its own `IsAuthenticated` check (OK).
- **Logout**: `FormsAuthentication.SignOut(); Session.Clear(); Session.Abandon();`
- **Passwords**: PBKDF2-SHA256, 16-byte random salt, 600k iterations, constant-time compare; legacy unsalted SHA-256 accepted and upgraded on login.
- **Throttle**: in-memory, per IP+email, 5 failures → 5-minute block.
- **DB**: `DBHelper` wraps `SqlConnection`/`SqlCommand`/`SqlDataAdapter` in `using`; parameter arrays; no try/catch (callers must handle). Integrated Security, no secrets in config.

### Schema review (EXECUTED against live DB via sys.* catalog queries)
| # | Finding | Severity |
|---|---|---|
| S1 | `Users.Email` UNIQUE (`UQ_Users_Padded_Email`), collation `SQL_Latin1_General_CP1_CI_AS` → case-insensitive dupes blocked by DB. OK | — |
| S2 | All PKs present. All FKs present. | — |
| S3 | FKs with **NO ACTION** on delete: MealPlanItems→MealPlans, MealPlanItems→FoodItems, Questions→Assessments, Submissions→Assessments, Comments→DiscussionPosts, DiscussionPosts→LearningResources, Assessments→LearningResources, Enrollments→*, LearningResources→Categories, FoodItems→FoodCategories, every →Users FK. App code must delete children first or catch FK error 547 (verify per page in Phase 1/2). | Medium (design) |
| S4 | No CHECK ≥ 0 on FoodItems Calories/Protein/Carbs/Fat (DB accepts negatives). | Low |
| S5 | No CHECK on `Users.Role` (any string allowed); user 002 still has legacy role `Member`. | Low |
| S6 | No UNIQUE on `Categories.CategoryName`, `FoodCategories.CategoryName`, `FoodItems.FoodName`, `Enrollments(UserID,ResourceID)`, `MealPlanItems(MealPlanID,FoodItemID)`. | Low |
| S7 | `LessonBlocks.MediaID` has no FK to `LessonMedia` (orphan risk). | Low |
| S8 | `Submissions.Score` INT with no 0–100 CHECK. | Low |
| S9 | No non-clustered indexes on FK columns (UserID etc.). Performance only. | Info |
| S10 | Types OK: nutrition DECIMAL(10,2), Servings DECIMAL(8,2) CHECK > 0 (max 999,999.99), dates DATETIME. | — |
| S11 | `CreateDatabase.sql` is out of date vs live DB (missing IsEmailVerified, Questions.QuestionType/OptionsJson/SortOrder, Assessments.IsDeleted/Version); fresh install needs all migrations in README order. | Low (docs) |
| S12 | `AddEmailVerificationCodes.sql` contains `DROP TABLE dbo.EmailVerificationTokens` (legacy table). Not run by QA. | Info |

Row counts at start: Users 9, Categories 4, LearningResources 9, Assessments 9, Questions 27, Submissions 4, FoodCategories 7, FoodItems 40, MealPlans 1, MealPlanItems 4, DiscussionPosts 0, Comments 0, Enrollments 0, LessonSections/Blocks/Media 0, EmailVerificationCodes 1.

### Config review (STATIC)
- `compilation debug="true"` → must be false for submission/deploy (also enables the local demo verification code path).
- `customErrors mode="RemoteOnly"` with no `defaultRedirect` → localhost sees YSOD; remote sees generic ASP.NET error page. No 404 page.
- No `requireSSL` (README acknowledges). No security headers (X-Frame-Options, CSP) — verify in Phase 3.
- `AddLesson.aspx` allows 1 GiB uploads, 2 h execution timeout (Admin only).
- `EmailVerification:LocalDemoCode=999999` fallback only when localhost + debug + no SMTP creds.
- Request validation not disabled in Web.config (check per page in Phase 1).
- Pre-existing data notes: user 002 email stored upper-case `TP078889@…`; two Admin accounts (001, 1005); UserID gap 002 → 1002.

## Phase 1 — Static review (all 31 pages, LessonMedia.ashx, App_Code, Scripts) — STATIC

### Clean results
- **SQL injection**: every query (ExecuteQuery/NonQuery/Scalar and raw SqlCommand) uses parameters. No string-built SQL found (regex scan + manual read of every .cs). `MealBuilder.CreateSection` builds a DataView RowFilter from a server-side int constant only.
- **Passwords**: PBKDF2-SHA256 600k + 16-byte salt; never stored in Session/ViewState/labels; TextMode=Password fields do not round-trip.
- **Authorisation**: central guard in Global.asax covers every /Admin and /Students page **including postbacks** (runs on every request); every page also has its own Page_Load check. No page missing a guard.
- **IDOR**: QuizResult, MealPlanDetail, MyMealPlans, Dashboard all filter by `Session UserID`. Profile only edits the current user.
- **Open redirect**: none (no returnUrl handling anywhere; all redirects are app-relative constants + int IDs).
- **CSRF**: ViewStateUserKey = SessionID set globally.
- **ValidateRequest**: never disabled. No `<%= %>` of user data. JS uses textContent/value; innerHTML only with numeric keys.
- Quiz scoring maths correct: `round(correct*100/total, AwayFromZero)`; MCQ answer stored as option index and compared to RadioButton value.
- Meal plan save uses a transaction; Food delete blocked when used in plans; thread delete transactional; last-admin demotion and self-demotion/self-delete blocked.

### Candidate findings (to confirm dynamically)
| Tmp ID | File:line | Finding |
|---|---|---|
| F01 | Students/MealBuilder.aspx:146 | `aria-label='<%# "Servings of " + Eval("FoodName") %>'` — unencoded, single-quoted attribute on a plain span → attribute-injection XSS via FoodName (Admin-entered; `'` + `onmouseover=` passes request validation). Apostrophe in any food name breaks markup. |
| F02 | Admin/ManageResources.aspx:19, Students/LessonViewer.aspx:13 | `HyperLinkField DataTextField="Title"` — HyperLinkField has no HtmlEncode (verified via reflection), renders raw. Defence-in-depth (request validation blocks `<tag` at input). |
| F03 | Account/Profile.aspx.cs:52, Students/Dashboard.aspx.cs:104 | Email can be changed without re-verification; IsEmailVerified stays 1. Name validation weaker than Register (no IsValidFullName). Profile editor duplicated in two places. |
| F04 | Students/Discussion.aspx.cs:66-73 | No Post-Redirect-Get after inserting a post → refresh/re-POST duplicates the post. |
| F05 | Admin/ManageResources.aspx.cs:65 + Admin/AddQuiz.aspx.cs:115 | Quiz delete is a soft delete (row kept) and FK Assessments→LearningResources is NO ACTION → any lesson that ever had a quiz can never be deleted (all 9 seeded lessons). |
| F06 | Students/LessonViewer.aspx.cs:82 | `btnComplete_Click` inserts Enrollments for the query-string LessonID with no existence check / try-catch → FK 547 unhandled if lesson deleted/tampered. |
| F07 | Global | Request validation (`<b`, `<script`) throws HttpRequestValidationException that no page handles → YSOD (local) / generic 500 (remote). |
| F08 | Many Page_Load methods | DB calls without try/catch (Browse, ResourceDetail, LessonViewer, Quiz, Dashboard x2, MyMealPlans, MealPlanDetail, Discussion, PostDetail, ManageFood, ManageUsers, ManageResources BindAll, Profile save dup-check). |
| F09 | Students/MyMealPlans, MealPlanDetail | Students cannot rename or delete their own plans (no Update/Delete on student side); students cannot edit/delete own posts/replies. |
| F10 | Students/MealPlanDetail.aspx.cs:32 | Totals recomputed from *current* FoodItems values → admin edits silently change historical plans (documented on page, still a data-integrity design risk). |
| F11 | Admin/ManageUsers.aspx:29 | Delete user has no confirmation prompt (other deletes have confirm()). |
| F12 | Public/Browse.aspx.cs:46 | LIKE wildcards `%` `_` `[` not escaped → `%` returns all lessons, `_` matches any char. |
| F13 | Account/Login.aspx.cs:41 | Non-existent email skips the 600k PBKDF2 → response-time difference reveals which emails exist. |
| F14 | Account/Logout.aspx.cs | Logout via GET (CSRF logout). Low. |
| F15 | Admin/AddLesson.aspx.cs:70,160 | Mojibake in user-visible messages ("1â€“30", "2â€“150"). Zero sections → "Invalid section order." |
| F16 | Admin/DiscussionDetail.aspx.cs:26 | Delete with missing/invalid id redirects with "deleted" success message. |
| F17 | Students/MealBuilder.aspx.cs:66-73 | Food list re-bound in Page_Load on every postback; if foods change between render and click, the LinkButton's CommandArgument comes from the new binding (wrong food). |
| F18 | Admin/ManageUsers.aspx.cs:61 | Last-admin check is not atomic (two admins demoting each other concurrently → 0 admins). |
| F19 | Scripts/validation.js | Never referenced (dead). Compatibility stubs: Students/Assessment, AssessmentResult, Admin/ManageQuizzes, Account/MyEnrollments (redirect-only). |
| F20 | Account/Register + VerifyEmail | No password reset; unverified registrations never expire → anyone can "squat" an email; Resend sends mail to any unverified address every 60 s. |
| F21 | Students/MealBuilder.aspx.cs:336,347 | `Math.Round` default banker's rounding (12.5% → 12%); Quiz uses AwayFromZero — inconsistent. Info. |
| F22 | Students/Quiz.aspx.cs:113 | Every submit inserts a row; no idempotency → double-click = duplicate submissions. |
| F23 | Admin food/lesson categories | Categories/FoodCategories can be created but never renamed/deleted from the UI. |
| F24 | Admin/AddQuiz.aspx.cs:102 | OptionsJson NVARCHAR(4000): 6×300-char options with `&`/`'` escape to \uXXXX → truncation error → misleading "run AddQuizQuestionTypes.sql" message. |

## Phases 2–4 — Dynamic, cross-cutting, requirements (EXECUTED unless noted)
Scripts: Test-21-Register, 22-Login, 23-AuthMatrix, 24-Idor, 25-PublicAndIds, 26-MealBuilder, 27-Quiz, 28-LessonDiscussion,
29-Profile, 30-AdminFood, 31-AdminLessonQuiz, 32-AdminUsersDiscussions, 40-CrossCutting (+ ad-hoc reruns recorded under the same IDs).
Results: results/phase2-results.csv (287 rows: 228 PASS, 50 FAIL, 6 N/A, 3 INFO; 279 EXECUTED / 8 STATIC), results/auth-matrix.csv, results/crawl.csv.

QA-side mistakes found and corrected during the run (not app bugs): PS 5.1 script encoding (re-saved with BOM); validator-span regex;
L10 header parsing; AQ08 posted a disabled <select>; MD03 regex for reply target; CC01 `$a`/`$A` case-insensitive variable clash;
390 px screenshots invalid (headless Edge 496 px minimum) → re-shot at 500 px. Each affected test was re-run and the CSV row replaced.

Confirmed bugs → TEST_REPORT.md §5 (BUG-01..BUG-28). Live XSS payload food (ID 2005) renamed to "QA_TEST_ XSS payload neutralised".
QA IIS Express (:5088) stopped at the end of the audit. Final report: TEST_REPORT.md (project root).

## Fix round (2026-10-31) — approved: BUG-01,02,05,07,08,09,11,12,13,14,15,17 + BUG-03 (lock email, add password change),
## BUG-04 (lesson delete removes its quiz), BUG-06 (fixed plan totals), BUG-21 (students delete plans)
Each fix: edit → aspnet_compiler (exit 0) → Test-50-FixVerification.ps1 -Bugs BUG-xx → results/fix-verification.csv.
Result: 52/52 checks PASS. DB migration Database/AddMealPlanItemNutrition.sql run on WAPP_G4 (additive; totals unchanged).
Regression: Test-22..28, Test-40 re-run → results/post-fix-*.csv; no regressions (remaining FAILs explained in TEST_REPORT §10.3).
QA-side slips during fix round: BUG-07 average skewed by warm-up (switched to median); BUG-09 '_' expectation (QA titles contain '_');
BUG-03 validator-span regex; BUG-14 curly-quote mojibake in test script; BUG-21 `$pid` is a PowerShell built-in. All re-run.
Line endings verified: all edited files CRLF like HEAD. Nothing committed.

## Fix round 2 (2026-11-01) — approved: BUG-19, BUG-26, BUG-10, HyperLinkField title encoding, Student nav, BUG-27, BUG-23, BUG-28. BUG-16 declined (single Admin).
All checks in results/fix-verification.csv: 102/102 PASS (both rounds). Migration Database/AddDataIntegrityConstraints.sql run on WAPP_G4 (0 violations; idempotent).
Regression: results/post-fix2-*.csv — no new failures; crawl 286 URLs, 0 broken. QA server had stopped between sessions; affected batch re-run.
QA-side slips: TITLES test quote nesting + relative href expectation; mark-complete test used an already-completed lesson. Line endings / BOM verified unchanged. Nothing committed.
