# NutriLearn (LearningHub) — QA & Security Test Report

| | |
|---|---|
| Project | NutriLearn / LearningHub — CT050-3-2-WAPP group assignment (ASP.NET Web Forms, .NET Framework 4.8, LocalDB `WAPP_G4`) |
| Code audited | `C:\Suhayb PC\Bachelor's Year 2\Semester 2\Web Applications\LearningHub`, git HEAD `77d3113` (clean tree) |
| Date | 2026-10-31 |
| Test server | Separate IIS Express instance on `http://localhost:5088`, using pickup-folder email so no real email was sent (see §2.3) |
| Source changes | **None.** QA only created `TEST_REPORT.md` and `/qa-tests/*` |

---

## 1. Executive summary

> **Current status (after fix round 2, 2026-11-01):**
> - **22 of the 28 bugs are fixed and re-tested.** Round 2 added BUG-10, 19, 23, 26, 27 and 28, plus two extra items: encoding of lesson titles shown by HyperLinkField, and new Student nav links.
> - **BUG-16 is won't-fix** (only one Admin account). **5 Low bugs remain open:** BUG-18, 20, 22, 24 and 25.
> - **Tests:** all **102 verification checks pass**, and the regression re-run found no new problems (0 broken links in 286 crawled URLs; the authorisation matrix includes the new Manage Categories page).
> - **Database:** two migrations were run on WAPP_G4 (AddMealPlanItemNutrition.sql, AddDataIntegrityConstraints.sql). Teammates must run both. See §10.

> **Fix round (2026-10-31, approved by the project owner):**
> - **16 of the 28 bugs are fixed and re-tested:** BUG-01, 02, 03, 04, 05, 06, 07, 08, 09, 11, 12, 13, 14, 15, 17 and 21. That covers the only High bug and **all 6 Medium bugs**.
> - **Tests:** all **52 verification checks pass** (EXECUTED against the rebuilt site; build exit 0, 0 warnings). A regression re-run of the original suites found **no regressions**: 0 broken links in 262 crawled URLs, the authorisation matrix and IDOR checks pass, and Meal Builder and quiz maths are unchanged.
> - **Changes:** 28 files changed, 5 files added, and 1 additive database migration was run (§10).
> - **Remaining open bugs:** 12, all Low/Info (BUG-10, 16, 18, 19, 20, 22–28).
>
> Sections 3–4 below are the **pre-fix baseline**. §5 marks each bug's status, and §10 has the before/after results.

**Overall health: good foundations, with a clear set of robustness and polish bugs to fix.**

The security fundamentals are strong.
- Every database query is parameterised. **No SQL injection** was possible: 40+ injection payloads were tried against every form and ID.
- Passwords use salted PBKDF2-SHA256 with 600,000 iterations.
- One central guard in `Global.asax.cs` protects every Admin and Student page, including postbacks. The **authorisation matrix passed for all 31 pages × 4 roles**, plus 13 URL-trick variants.
- **No IDOR**: Student 2 could not read Student 1's meal plans or quiz results.
- CSRF protection (`ViewStateUserKey`) and the quiz-version concurrency check both work.

Quiz scoring and Meal Builder totals were checked by hand and are **exactly correct**.

The main problems are:

1. **No friendly error handling (High).** Any text containing `<tag`, such as `<b>` in a discussion post or `<script>` in the name field, a tampered form, or a database foreign-key error shows the ASP.NET "Yellow Screen of Death" with a stack trace. This was hit **33 times** during testing. There is also no custom 404 page, and `debug="true"` is still set.
2. **One stored XSS** in the Meal Builder plate (`MealBuilder.aspx:146`). An Admin-entered food name can inject an `onmouseover` attribute into student pages.
3. **Data-integrity / UX bugs:**
   - Refreshing after posting a discussion creates a duplicate post.
   - Any lesson that ever had a quiz can never be deleted.
   - Saved meal plans silently change when an Admin edits a food.
   - A student can change their email to an unverified address and stay "Verified".
   - Login response time reveals which emails are registered.

**Issue counts (28 distinct bugs; one root cause can explain several failed tests):**

| Severity | Count | Bug IDs |
|---|---|---|
| Critical | **0** | — |
| High | **1** | BUG-01 |
| Medium | **6** | BUG-02 … BUG-07 |
| Low | **18** | BUG-08 … BUG-25 |
| Info | **3** | BUG-26 … BUG-28 |

**Test execution:** 287 recorded test cases.

- **279 EXECUTED (97.2 %)**: real HTTP requests against the running site, with results checked against the database.
- **8 STATIC (2.8 %)**: inferred from reading the code.
- Results: 228 PASS · 50 FAIL · 6 N/A · 3 INFO.
- Separately, Phase 1 was a **STATIC** line-by-line review of all 31 pages, 1 handler, the master page, Global.asax, 15 App_Code files, 7 JS files, 6 CSS files and 16 SQL scripts.

---

## 2. What was tested

### 2.1 Pages and features covered

Every `.aspx` page found by scanning the project (31) plus `LessonMedia.ashx`. The folder is `/Students` (plural). "Manage Lessons" is `Admin/ManageResources.aspx` + `Admin/AddLesson.aspx`, and quizzes are stored in `Assessments`.

| Area | Pages | Method |
|---|---|---|
| Public | Default, Browse, ResourceDetail, About | EXECUTED (load, search edge cases, invalid IDs, locked content) |
| Account | Register, VerifyEmail, Login, Logout, Profile, MyEnrollments (redirect stub) | EXECUTED (registration matrix, verification via pickup email, login/logout/session/throttle, profile edits) |
| Students | Dashboard, LessonViewer, Quiz, QuizResult, MealBuilder, MyMealPlans, MealPlanDetail, Discussion, PostDetail, Assessment & AssessmentResult (redirect stubs) | EXECUTED (CRUD, scoring maths, totals by hand, duplicates, tampering, IDOR) |
| Admin | Dashboard, ManageResources, AddLesson, AddQuiz, ManageQuizzes (redirect stub), ManageFood, AddIngredient, ManageUsers, ManageDiscussions, DiscussionDetail | EXECUTED (insert/update/delete incl. dependents, concurrency, counts vs SQL) |
| Cross-cutting | Authorisation matrix, link crawl (Guest 34 / Student 119 / Admin 107 URLs), 404/error pages, file exposure (28 paths), headers, ViewState tampering, two-tab edits, encoding, desktop + narrow layout | EXECUTED |
| Code / config / schema | All .cs, .aspx, .master, Web.config, Global.asax, SQL scripts; live DB catalog (keys, FKs, constraints) | STATIC + EXECUTED (catalog queries) |

### 2.2 Phase 0 — build and environment (EXECUTED)

- **Build:** `aspnet_compiler -v /LearningHubQA -p <root> -errorstack` (in-place compile; output goes only to the ASP.NET temp folder). **Exit 0, 0 errors, 0 warnings.** This is the same compiler VS uses for a Web Site project; the project has no `.csproj`.
- **Run:** your VS IIS Express was already serving the site on `:64295`. I left it untouched and used a second instance on `:5088`.
- **Auth model:** a signed Forms-auth cookie (30 min, HttpOnly, SameSite=Lax) plus an InProc session.
  - On every request, `Global.asax.cs` reloads Role / IsEmailVerified from the database.
  - `/Admin/*` requires Admin; `/Students/*` requires login and sends Admins to their own dashboard.
  - Protected pages are sent with `no-store`.
  - Logout calls `SignOut()`, `Session.Clear()` and `Session.Abandon()`.
- **Database layer:** `DBHelper` wraps connection, command and adapter in `using` blocks and takes parameter arrays. It has no try/catch, so each page is responsible for its own error handling.

### 2.3 Things not tested, or tested differently, and why

| Item | Why |
|---|---|
| Real Gmail delivery | **Real Gmail SMTP credentials are set** in your user environment (`LEARNINGHUB_SMTP_USERNAME=introtoai82@gmail.com`). Registering on your VS instance would have emailed real addresses, so QA ran its own IIS Express with `LEARNINGHUB_EMAIL_DELIVERY_METHOD=PickupDirectory` (the README's test mode). Codes were read from `%TEMP%\qa\mail`. |
| What *remote* users see on errors | `customErrors=RemoteOnly`; every request from this machine counts as local. Remote behaviour is inferred (STATIC). |
| Completely empty database | Not executed, because it would mean deleting your data. Empty states were verified in code (STATIC, EMPTY01) and with a brand-new user (EXECUTED, EMPTY02). |
| Demoting the last Admin; two real students saving at once | Would modify real accounts. STATIC (MU05, CC02). |
| True 390 px phone width; colour contrast | Headless Edge enforces a 496 px minimum layout width (proven with a calibration page), so narrow testing used 500 px. No contrast tool is available. |
| Image/video upload in AddLesson | Not executed; no large media was uploaded to your App_Data. Upload validation (magic bytes, size limits, decode check) was reviewed STATIC. |
| Repo's own `Tests/*.ps1` | They need PowerShell 7, which isn't installed, and they create and delete accounts. Not run. |
