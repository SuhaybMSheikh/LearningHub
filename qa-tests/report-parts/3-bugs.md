
---

## 5. Bug list (sorted by severity)

Each "Fix" says whether it is a **safe, small fix** or **needs a team decision**. No code has been changed yet.

### BUG-01 — Unhandled errors show a stack-trace page; no custom error/404 pages — **High**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **Why High:** students and markers hit it with ordinary input. Typing `<b>`, `<i>` or `<script>` into any text box (discussion post, plan name, profile name, search, food name, lesson title) or the URL crashes the page. That happened **33 times** in testing (R11, BR06, MB14, DS05, PR05, AF09, AL06, ID01s–ID12s …). Locally the page shows the full stack trace; remotely it shows a generic ASP.NET error. The same crash happens for tampered forms (BR13, MB02, AF11), a tampered ViewState (VS01), a FK error (LV04) and unknown URLs (ERR-*). Markers usually try `<script>` on a registration form.
- **Files:** `Web.config:24` (`debug="true"`), `Web.config:33` (`customErrors mode="RemoteOnly"`, no `defaultRedirect`, no 404 page), `Global.asax.cs:79-83` (`Application_Error` only logs).
- **Steps:** Register → Full name `QA<b>x</b>` → Create account → HTTP 500 "A potentially dangerous Request.Form value was detected…" plus stack trace.
- **Expected vs actual:** expected a friendly message ("Please don't use < or > characters") or a custom error page; actual is the YSOD.
- **Root cause:** ASP.NET request validation (a good security feature) throws `HttpRequestValidationException` before page code runs, and nothing turns that into a friendly page.
- **Fix (safe, small, two parts):**
  1. Add friendly error pages in `Web.config`:
     ```xml
     <compilation debug="false" targetFramework="4.8"/>
     <customErrors mode="On" defaultRedirect="~/Public/Error.aspx" redirectMode="ResponseRewrite">
       <error statusCode="404" redirect="~/Public/NotFound.aspx"/>
     </customErrors>
     ```
     Add two simple pages, `Public/Error.aspx` and `Public/NotFound.aspx`, that use the master page.
  2. *(Optional, nicer)* In `Global.asax.cs Application_Error`, catch `HttpRequestValidationException`, then `Server.ClearError()` and redirect to `~/Public/Error.aspx?reason=html`, which says "Your text contained `<` or `>` characters…".

  *Team decision:* keep `debug="true"` while developing and set it to false for submission.

### BUG-02 — Stored XSS: food name injected into Meal Builder plate row — **Medium**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **Why Medium:** real, confirmed script execution in student browsers (XSS01). The attacker must be an Admin (a trusted role), which keeps it below High. Separately, **any** food name with an apostrophe (for example "Hershey's") already produces broken HTML.
- **File:** `Students/MealBuilder.aspx:146` — `aria-label='<%# "Servings of " + Eval("FoodName") %>'` on a plain `<span>`. The value is not encoded, and it sits inside a single-quoted attribute.
- **Steps:**
  1. Admin → Add ingredient → name `QA_TEST_ Hershey's x' onmouseover='alert(document.domain)' data-x='` (no `<`, so request validation allows it).
  2. A student adds it to their plate.
  3. The page contains `aria-label='Servings of QA_TEST_ Hershey's x' onmouseover='alert(document.domain)' data-x=''`, a real event-handler attribute.
- **Expected vs actual:** expected the name to be HTML-encoded, as everywhere else (cards, grids — XSS02/XSS03 PASS); actual is raw output.
- **Fix (safe, one line):** use the encoding data-binding syntax `<%#:`:
  ```aspx
  <span class="serving-stepper" aria-label='<%#: "Servings of " + Eval("FoodName") %>'>
  ```
  *(QA already renamed the test food to `QA_TEST_ XSS payload neutralised`, so no live payload remains in your database.)*

### BUG-03 — Email can be changed to an unverified address without re-verification — **Medium**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **Why Medium:** it undermines the email-verification feature. A student can switch to any unregistered address (for example someone else's) and it still shows **Verified**. Because there is no password reset (BUG-22), the real owner of that address can't register with it later either.
- **Files:** `Account/Profile.aspx.cs:50-58`; the same code is duplicated in `Students/Dashboard.aspx.cs:102-111`.
- **Steps:** Student 2 → My Profile → change email to `qa_test_changed@example.com` → "Profile saved." → DB `IsEmailVerified=1`, no verification email sent (PR03).
- **Root cause:** the UPDATE only sets FullName and Email.
- **Fix (needs a team decision on the user flow), simplest version:** when the email changes, set `IsEmailVerified=0`, call `EmailVerificationService.CreateAndSend`, log the user out and send them to `VerifyEmail.aspx`. Alternatively, make the email field read-only on the Profile page.

### BUG-04 — Any lesson that ever had a quiz can never be deleted — **Medium**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **Why Medium:** it breaks the Delete part of lesson CRUD (an assessed requirement). All 9 seeded lessons have quizzes, so **no seeded lesson can be deleted**.
- **Files:** `Admin/AddQuiz.aspx.cs:115` (quiz delete is a *soft* delete; the row is kept with `IsDeleted=1`), `Admin/ManageResources.aspx.cs:65` (lesson delete), schema FK `Assessments.ResourceID → LearningResources` with NO ACTION.
- **Steps (ADL4, clean repro):**
  1. Create lesson `QA_TEST_ Lesson Three`.
  2. Add a quiz, then delete the quiz (no student ever took it).
  3. Delete the lesson → "This lesson has related activity and cannot be deleted yet."
- **Root cause:** the soft-deleted Assessment row still references the lesson.
- **Fix (needs a team decision):** either
  - (a) in `gvResources_RowDeleting`, inside one transaction, delete the lesson's *soft-deleted* quizzes that have no submissions (Questions first, then Assessments) before deleting the lesson; or
  - (b) show a clearer message ("This lesson has a quiz or student activity; delete the quiz results first").

  Option (a) is about 10 lines.

### BUG-05 — Refreshing after posting a discussion creates a duplicate post — **Medium**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **File:** `Students/Discussion.aspx.cs:66-73` — after the INSERT, the page re-renders (HTTP 200) instead of redirecting.
- **Steps (DS07):** post a message → press F5 → browser "Resend?" → OK → the same post appears twice (posts 1→2).
- **Fix (safe, small):** use Post-Redirect-Get, as `PostDetail` already does for replies:
  ```csharp
  Response.Redirect("~/Students/Discussion.aspx?LessonID=" + lessonId + "&posted=1");
  ```
  In `Page_Load`, when `posted=1`, show "Discussion posted.".

### BUG-06 — Saved meal plans silently change when an Admin edits a food — **Medium**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **Why Medium:** a saved record should reflect what the student saved. It doesn't crash, but the totals the student saved are lost.
- **Files:** `Students/MealPlanDetail.aspx.cs:32-37`, `Students/MyMealPlans.aspx.cs:16` (totals = servings × *current* FoodItems values).
- **Steps (AU02):** save a plan containing `QA_TEST_ Food A` (100 kcal) → plan shows 280 kcal → Admin edits the food to 300 kcal → the same plan now shows 480 kcal.
- **Fix (needs a team decision):** either
  - (a) store a copy of Calories/Protein/Carbs/Fat in `MealPlanItems` when the plan is saved (schema change: 4 columns plus the INSERT); or
  - (b) keep the current behaviour but document it in the report as intentional (the pages already say "Current totals").

### BUG-07 — Login response time reveals which emails are registered — **Medium**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **File:** `Account/Login.aspx.cs:41`. When the email doesn't exist, `VerifyPassword` (600,000 PBKDF2 iterations) is skipped.
- **Evidence (L04.t, run twice):** wrong password for an existing email averaged **1,648 ms**; unknown email averaged **7 ms**. The on-screen message is identical, but timing leaks the answer.
- **Fix (safe, small):** when the row is not found, still run a dummy hash so both paths take the same time:
  ```csharp
  private static readonly string DummyHash = AuthHelper.HashPassword("dummy-password-for-timing");
  ...
  bool ok = AuthHelper.VerifyPassword(txtPassword.Text, row == null ? DummyHash : row["PasswordHash"].ToString()) && row != null;
  ```

### BUG-08 — "Mark lesson complete" crashes for a deleted or tampered lesson — **Low**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **File:** `Students/LessonViewer.aspx.cs:77-92`. The INSERT into `Enrollments` has no existence check and no try/catch.
- **Steps (LV04):** open lesson 2 → change the form's URL to `LessonID=999999` (or the Admin deletes the lesson while it's open) → click Mark complete → HTTP 500 FK violation `FK__Enrollmen__Resou…`.
- **Fix (safe, small):** add `AND EXISTS (SELECT 1 FROM LearningResources WHERE ResourceID=@LessonId)` to the INSERT branch, and wrap the call in `try { … } catch (SqlException) { lblMessage.Text = "This lesson is no longer available."; return; }`.

### BUG-09 — Browse search treats `%`, `_` and `[ ]` as wildcards — **Low**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **File:** `Public/Browse.aspx.cs:46-47` (`LIKE N'%' + @Search + N'%'`).
- **Evidence:** searching `%`, `_` or `[a-z]` returns all 9 lessons (BR02, BR03, BR12).
- **Fix (safe, small):** use `CHARINDEX(@Search, r.Title) > 0 OR CHARINDEX(@Search, c.CategoryName) > 0`, as the Admin pages already do.

### BUG-10 — Double-clicking "Submit answers" saves the quiz twice — **Low**
- **Status: ✅ FIXED and re-tested in fix round 2 (2026-11-01). See §10.5.**
- **File:** `Students/Quiz.aspx.cs:113-122`. **Evidence:** QZ09, two identical POSTs → 2 rows.
- **Fix (safe, small):** disable the button on click:
  ```aspx
  OnClientClick="this.disabled=true;" UseSubmitBehavior="false"
  ```
  For a server-side guarantee, store a one-time token in ViewState and Session and reject a repeat. Note that Meal Builder save is already protected (MB17 PASS), thanks to the session lock and clearing the plate.

### BUG-11 — Profile name rules are weaker than registration; the profile editor is duplicated — **Low**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **Files:** `Account/Profile.aspx.cs:35`, `Students/Dashboard.aspx.cs:87` (length check only), versus `AuthHelper.IsValidFullName` used at registration.
- **Evidence:** PR04, name `12` accepted (registration rejects names without a letter).
- **Fix (safe, small):** replace the length check with `!AuthHelper.IsValidFullName(name)`. *Team decision:* remove the duplicate editor from the Dashboard and link to `Account/Profile.aspx`.

### BUG-12 — Deleting a user has no confirmation prompt — **Low**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **File:** `Admin/ManageUsers.aspx:29-30` (CommandField). Every other delete uses `confirm()` (MU07).
- **Fix (safe, small):** replace the CommandField delete with a TemplateField `LinkButton CommandName="Delete" OnClientClick="return confirm('Delete this user? This cannot be undone.');"`.

### BUG-13 — Misleading "deleted" message when the item was already deleted — **Low**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **Files:** `Admin/ManageFood.aspx.cs:37-40`, `Admin/ManageUsers.aspx.cs:99-103`, `Admin/ManageResources.aspx.cs:65-69`, `Admin/DiscussionDetail.aspx.cs:26`.
- **Evidence:** AD03, MU08, ADL2, MD05 (stale page / second tab).
- **Fix (safe, small):** check the return value of `ExecuteNonQuery` (rows affected), as `gvReplies_RowDeleting` already does: `lblMessage.Text = deleted == 1 ? "…deleted." : "It was already deleted.";`.

### BUG-14 — Lesson editor shows garbled and confusing messages — **Low**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **File:** `Admin/AddLesson.aspx.cs:70` and `:160` contain mojibake (`1â€“30`, `2â€“150`), shown to the user in AL05. In AL04, zero sections gives "Invalid section order." because `Split(',')` without `RemoveEmptyEntries` returns `[""]` (line 69).
- **Fix (safe, small):** retype the dash as `-` (or `–`) and save the file as UTF-8. Add `if (keys.Length == 1 && keys[0] == "") throw new ArgumentException("Add at least one section.");`.

### BUG-15 — Long unbroken text is cut off in the Lesson Viewer and Post Detail — **Low**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **Evidence:** UI01. At 500 px, a 20,000-character word runs past the card and is clipped (`.app-page { overflow: clip }`, with no `overflow-wrap` on lesson and post paragraphs).
- **Fix (safe, small, CSS only):** in `Content/Theme3D.css`, add `.public-page .app-page p, .public-page .app-page td { overflow-wrap: anywhere; }`.

### BUG-16 — Two Admins editing the same food: the last save silently wins — **Low**
- **Status: ⛔ Won't fix (team decision): the system has only one Admin account, so two Admins can't edit at the same time.**
- **File:** `Admin/AddIngredient.aspx.cs:94-97` (UPDATE with no version check). The same applies to `AddLesson` (STATIC). **Evidence:** CC01, tab A's change was lost without warning. The quiz editor already prevents this (AQ09 PASS).
- **Fix (team decision):** add a `rowversion` column, or compare the original values in the `WHERE` clause. Otherwise, document it as a known limitation.

### BUG-17 — No security headers; version headers are disclosed — **Low**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **Evidence:** HDR01, no `X-Frame-Options` (clickjacking), `X-Content-Type-Options` or CSP. HDR02, `X-AspNet-Version: 4.0.30319` and `X-Powered-By: ASP.NET` are sent (`X-SourceFiles` appears only under IIS Express).
- **Fix (safe, small, Web.config):**
  ```xml
  <httpRuntime targetFramework="4.8" enableVersionHeader="false"/>
  <system.webServer><httpProtocol><customHeaders>
    <remove name="X-Powered-By"/>
    <add name="X-Frame-Options" value="SAMEORIGIN"/>
    <add name="X-Content-Type-Options" value="nosniff"/>
  </customHeaders></httpProtocol></system.webServer>
  ```

### BUG-18 — Session ID is not regenerated at login — **Low**
- **Status: ⏳ Open (not in the approved fix list).**
- **File:** `App_Code/AuthHelper.cs:131-138` (`Session.Clear()` only). **Evidence:** L14, the same `ASP.NET_SessionId` is used before and after login.
- **Impact is low** because identity comes from the signed Forms-auth cookie, which *is* re-issued, and `Global.asax` reloads Role from the database on every request.
- **Fix (optional):** after login, expire the `ASP.NET_SessionId` cookie and redirect, so a new session starts.

### BUG-19 — Non-public files are downloadable over HTTP — **Low**
- **Status: ✅ FIXED and re-tested in fix round 2 (2026-11-01). See §10.5.**
- **Evidence:** `/PROJECT_ROADMAP.txt` (200, no secrets) and `/Claude outputs/*.png` (200, 9 screenshots including the Admin dashboard). Everything sensitive is blocked: `Web.config`, `.cs`, `App_Code`, `App_Data`, `bin`, `.sql`, `.git`, `.ps1`, `.md` (FILE-* PASS).
- **Fix (safe):** move `Claude outputs/` and `PROJECT_ROADMAP.txt` out of the web root (or into `/Docs`, which isn't served for `.md`). They also count as leftover junk for marking (§7).

### BUG-20 — Page_Load database calls have no try/catch — **Low (STATIC)**
- **Status: ⏳ Open (not in the approved fix list).**
- **Files:** `Public/Browse.aspx.cs:14`, `Public/ResourceDetail.aspx.cs:20`, `Students/LessonViewer.aspx.cs:20`, `Students/Quiz.aspx.cs:16,32`, `Students/Dashboard.aspx.cs:15`, `Students/MyMealPlans.aspx.cs:13`, `Students/MealPlanDetail.aspx.cs:20`, `Students/Discussion.aspx.cs:15,58,66`, `Students/PostDetail.aspx.cs:23,59,67`, `Students/MealBuilder.aspx.cs:66`, `Admin/Dashboard.aspx.cs:14`, `Admin/ManageFood.aspx.cs:13`, `Admin/ManageUsers.aspx.cs:19,67`, `Account/Profile.aspx.cs:17,41`.
- **Impact:** if LocalDB is stopped, these pages show a YSOD. BUG-01's custom error page covers this generally, which makes it the cheapest fix.

### BUG-21 — Students cannot rename or delete their own meal plans, posts or replies — **Low (feature gap)**
- **Status: ✅ FIXED and re-tested on 2026-10-31. See §10 for the change and before/after results.**
- **Evidence:** IDOR6 / F09. There is no edit or delete endpoint on the student side.
- **Fix (team decision):** add "Delete plan" to `MealPlanDetail` (`DELETE MealPlanItems …; DELETE MealPlans WHERE MealPlanID=@Id AND UserID=@UserId` in a transaction) and "Rename". This also strengthens CRUD coverage in the member module.

### BUG-22 — No password reset; unverified accounts never expire; Resend can email any unverified address — **Low (STATIC)**
- **Status: ⏳ Open (not in the approved fix list).**
- **Files:** `Account/Register.aspx.cs:43-48` and `Account/VerifyEmail.aspx.cs:72-121`. A registration with someone else's email blocks that person forever ("account exists – sign in"). Resend can send one email per minute to any unverified address.
- **Fix (team decision):** let Register replace an *unverified* account with the same email, or delete unverified accounts older than N days; add "Forgot password".

### BUG-23 — Schema integrity gaps — **Low (STATIC + catalog queries)**
- **Status: ✅ FIXED and re-tested in fix round 2 (2026-11-01). See §10.5.**
- **Missing CHECK constraints:** no `CHECK (>= 0)` on FoodItems Calories/Protein/Carbs/Fat; no CHECK on `Users.Role` or `Submissions.Score` (0–100).
- **Missing UNIQUE constraints:** none on `Categories.CategoryName`, `FoodCategories.CategoryName`, `Enrollments(UserID,ResourceID)` or `MealPlanItems(MealPlanID,FoodItemID)`.
- **Missing FK:** `LessonBlocks.MediaID` has no FK to `LessonMedia`.
- **Out-of-date script:** `Database/CreateDatabase.sql` lacks columns that the migrations add (IsEmailVerified, QuestionType, OptionsJson, SortOrder, IsDeleted, Version).
- **FK delete rules:** all core FKs are `NO ACTION`. The app handles this (blocked with messages: ADL3, AD01, MU06), except BUG-04 and BUG-08.
- **What's correct:** `Users.Email` *is* UNIQUE with a case-insensitive collation, all PKs and FKs exist, and the data types are right (DECIMAL nutrition, DECIMAL(8,2) servings with `CHECK > 0`).
- **Fix:** an optional migration script with the CHECK/UNIQUE constraints (team decision; existing data must be checked first).

### BUG-24 — Rare race conditions — **Low (STATIC)**
- **Status: ⏳ Open (not in the approved fix list).**
- `Admin/ManageUsers.aspx.cs:61`: two Admins demoting each other at the same moment can leave zero Admins (the count check isn't atomic).
- `Students/MealBuilder.aspx.cs:66-73`: the food list is re-bound on every postback, so if an Admin adds a food between page render and click, the button can map to a different food.
- `Admin/AddQuiz.aspx.cs:102`: `OptionsJson NVARCHAR(4000)` can overflow with 6×300-character options full of `&`/`'` (JSON-escaped to `&`), giving a misleading "run AddQuizQuestionTypes.sql" message.

### BUG-25 — Logout works via a plain GET link — **Low (STATIC)**
- **Status: ⏳ Open (not in the approved fix list).**
- **File:** `Account/Logout.aspx.cs`. Any page could log a user out with `<img src=".../Logout.aspx">`. This is a nuisance only. **Fix (optional):** make Logout a POST button in the master page.

### BUG-26 — Dead code and leftover files — **Info**
- **Status: ✅ FIXED and re-tested in fix round 2 (2026-11-01). See §10.5.**
- All 9 classes in `App_Code/Models/*` are never used.
- `Scripts/validation.js` is never referenced.
- Redirect-only stubs: `Students/Assessment.aspx`, `Students/AssessmentResult.aspx`, `Admin/ManageQuizzes.aspx`, `Account/MyEnrollments.aspx`.
- Non-app folders: `Claude outputs/`, `App_Data/MealBuilderOriginals/` (9 MB, different from the PNGs in use), `Tests/` (needs PS7).
- See §7 for the marking impact. **Fix:** remove or move them, or explain them in the report.

### BUG-27 — Inconsistent rounding — **Info**
- **Status: ✅ FIXED and re-tested in fix round 2 (2026-11-01). See §10.5.**
- `Students/MealBuilder.aspx.cs:336,347` and `MealPlanDetail.aspx.cs:66` use `Math.Round` with default banker's rounding (12.5 % → 12 %), while `Quiz.aspx.cs:112` uses `AwayFromZero`. **Fix:** pass `MidpointRounding.AwayFromZero` everywhere.

### BUG-28 — Lesson and food categories can be created but never renamed or deleted — **Info (feature gap)**
- **Status: ✅ FIXED and re-tested in fix round 2 (2026-11-01). See §10.5.**
- Categories are only created as a side effect of AddLesson and AddIngredient. Empty or misspelled categories stay forever.

---

## 6. Security findings

| Area | Result | Evidence |
|---|---|---|
| **SQL injection** | **None found.** All queries are parameterised (STATIC read of every file). 40+ payloads (`' OR 1=1 --`, `'; DROP TABLE Users; --`, `1' OR '1'='1` …) in every register/login field, search, IDs, plan names, posts and food names were stored as text or rejected. | R10, R10.2, L06.1–3, BR11, ID01–ID12, MB15, DS06 |
| **XSS** | **1 stored XSS** (BUG-02, Admin→Student), **now fixed** (`<%#:`, re-tested XSS01 PASS). Every other output is encoded: `<%#:`, `Mode="Encode"` Literals, BoundField `HtmlEncode`, `Server.HtmlEncode` in built HTML, JSON with `<` escaped, JS using `textContent`. `HyperLinkField` (no HtmlEncode property, verified via reflection) renders lesson titles raw in `ManageResources.aspx:19` and `LessonViewer.aspx:13`. **Fixed in round 2:** both are now TemplateFields with `<%#:` (verified with an HTML title inserted directly into the database). | XSS01–03, R09, DS06, MD01 |
| **Broken access control** | **None.** Guard in `Global.asax.cs` plus a per-page check. All 31 pages × Guest/Student/Student2/Admin correct, 13 URL variants (`/admin/`, `%41dmin`, path-info, `..`, `;.css`) blocked, Admin postbacks replayed from Student and Guest sessions rejected, role changes take effect on the next request, a deleted user's live session is ended. | §4, AZ-URL1–13, AZ-PB1–3, MU02, MU09 |
| **IDOR** | **None.** Plans and quiz results are filtered by the session's UserID. | IDOR1–5 |
| **Password handling** | **Good.** PBKDF2-SHA256, 16-byte random salt, 600k iterations, constant-time compare; legacy SHA-256 upgraded on login; never stored in Session/ViewState/labels; strong-password rule enforced server-side. Timing enumeration (BUG-07) **fixed** (both paths now ~2.1 s). Students can now **change their password** on My Profile (current password required, same strength rule, throttled). Still open: no "forgot password" (BUG-22). Login throttle works (5 tries → 5 min, L12) but is in-memory and per IP+email. | L03–L07, L12, R07 |
| **Session / CSRF** | Logout clears and abandons the session; protected pages are `no-store` (Back button safe, L10); `ViewStateUserKey` blocks cross-session form replay (VS02); ViewState is MAC-protected (VS01). Session ID not rotated at login (BUG-18). GET logout (BUG-25). | L10, L11, L14, VS01–03 |
| **Information leakage** | YSOD with stack trace (BUG-01) and version headers (BUG-17) are **fixed**: friendly error and 404 pages, `debug="false"`, no `X-AspNet-Version`/`X-Powered-By`, plus `X-Frame-Options` and `nosniff`. Roadmap and screenshots (BUG-19) **fixed in round 2**: moved to `/Docs`, and `Docs`, `Database`, `Tests` and `qa-tests` are blocked over HTTP. `Web.config`, source code, App_Data, bin, SQL and .git are **not** downloadable. The connection string uses Integrated Security with no password; SMTP credentials are kept in environment variables, not the repo. Seed credentials are in `Database/SeedTestAccounts.sql` comments and `README.md` (fine for local, remove before deployment). | ERR-*, HDR02, FILE-* |
| **Email verification** | Codes are salted PBKDF2, single-use, 10-minute expiry, 5 attempts. The local demo code (`999999`) only works on localhost + debug + no SMTP creds. Email change bypassed verification (BUG-03). **Fixed:** the email can no longer be changed at all. | R01b, PR03 |
| **Open redirect** | **None.** No `ReturnUrl` or redirect parameter is honoured anywhere. | STATIC |

---

## 7. Requirements coverage (Phase 4)

| Requirement | Status | Where it is satisfied |
|---|---|---|
| Interlinked pages | **MET** | `Site.Master` nav; dashboard cards (`Students/Dashboard.aspx:23-26`, `Admin/Dashboard.aspx:14-18`); lesson → quiz → result → discussion links. Crawl found **0 broken links** (Guest 34, Student 119, Admin 107 URLs). |
| HTML5 semantic elements | **MET** | `header`, `nav`, `main`, `footer` in `Site.Master:20-43`; 37 `section`, 7 `article`, 4 `aside`, 3 `details`; `type="email"`/`search`, `inputmode`, `autocomplete`. |
| CSS — external | **MET** | `Content/Site.css`, `Public.css`, `Theme3D.css`, `Account.css`, `Admin.css`, `MealBuilder.css`. |
| CSS — internal | **WEAK (only one)** | `Public/Browse.aspx:4` `<style>` (a single rule). Fine for the requirement; you may want a second example. |
| CSS — inline | **MET** | `Public/ResourceDetail.aspx:10`, `Students/LessonViewer.aspx:22`, `Students/PostDetail.aspx:12` (`style="white-space: pre-wrap"`). |
| Database **Insert** | **MET** | Register, Meal Builder save, discussion post/reply, mark complete, quiz submit; Admin AddIngredient, AddLesson, AddQuiz. |
| Database **Display** | **MET** | Browse, Lesson Viewer, Dashboards, My Meal Plans, Plan Detail, Quiz Results, all Admin grids. |
| Database **Update** | **MET** | Profile name and **password change**; Admin edit ingredient, lesson and quiz; Manage Users role; **rename lesson/food categories** (`Admin/ManageCategories.aspx`, round 2). |
| Database **Delete** | **MET** *(after fixes)* | Admin: delete ingredient, user, thread, reply, quiz; **lesson delete now also deletes its quiz** (BUG-04 fixed; still blocked if the lesson has discussion posts or student progress). Student: **delete own meal plan** (`Students/MealPlanDetail.aspx`, BUG-21 fixed). Admin: **delete unused categories** (`Admin/ManageCategories.aspx`, round 2). |
| Registration page | **MET** | `Account/Register.aspx` + `VerifyEmail.aspx`; role is always Student (tampering test R13 PASS). |
| Registered-member module requiring login | **MET** | `/Students/*` guarded (`Global.asax.cs:63-71` + each Page_Load). |
| Admin module requiring login | **MET** | `/Admin/*` requires Admin (same guard). |
| Form validation | **MET** | Validator controls on Register, Login, VerifyEmail, Profile, AddIngredient (Required, RegularExpression, Compare, ValidationSummary), plus server-side checks on every handler (`Page.Validate` / `IsValid` used where validators exist). Profile password form now has Required, RegularExpression and Compare validators too. BUG-01 (HTML input crash) and BUG-11 (weak name rule) are **fixed**. |
| Navigation support | **MET** | Role-aware nav (`Site.Master.cs`). The Student nav is now About · Dashboard · Quizzes · Meal Builder · My Meal Plans · Logout (round 2). Admin has dashboard cards, including the new Manage Categories. |
| File organisation / naming | **MET** *(after round 2)* | Clear `/Public /Account /Students /Admin /App_Code /Content /Scripts /Database` structure. Round 2 removed the leftovers: screenshots and roadmap moved to `/Docs`; unused `App_Code/Models/*`, `Scripts/validation.js` and 4 redirect stubs deleted (recoverable from git). `App_Data/MealBuilderOriginals/` is kept (source artwork; App_Data is never served). "Manage Lessons" is named `ManageResources.aspx`, and the `Assessments`/`Submissions` naming differs from the roadmap (README explains this). No TODO/FIXME comments were found. |

**UI sanity:** every routable page has a `<title>`, every `<img>` has `alt`, and every input has a `<label>` (UI05). Desktop layout at 1366 px is clean (UI03). At 500 px, grids scroll correctly (UI02); long words used to overflow (BUG-15) and now wrap (**fixed**). True phone width and colour contrast were not tested (§2.3).

---

## 8. Recommendations / nice-to-haves

> **Fix round 2 update:** items 3 (BUG-10), 4 (HyperLinkField), 11 (repo clean-up) and the Student-nav part of 12 are also done. Item 9 (BUG-16) is won't-fix (only one Admin). Still open: forgot password and expiring unverified accounts (item 6), the per-account throttle (item 5), and plan rename (item 10).
>
> **Fix-round update:** items 1, 2, 7 and 8 are done. The BUG-02/07/15/21 parts of items 4, 5, 10 and 12 are done, and so is the email part of item 6 (the email is now locked). Still open:
> - HyperLinkField encoding (item 4)
> - per-account throttle (item 5)
> - forgot password and expiring unverified accounts (item 6)
> - BUG-10 (item 3) and BUG-16 (item 9)
> - repo clean-up (item 11)
> - plan rename and Student nav links (items 10 and 12)

1. **Custom error and 404 pages, and `debug="false"`** for submission (BUG-01). This is the single most visible improvement.
2. **Post-Redirect-Get** everywhere a POST inserts: Discussion (BUG-05). Quiz, Meal Builder, replies and mark-complete already do it.
3. **One-click buttons:** disable Submit/Save on click (BUG-10).
4. **Encode at output, always:** fix BUG-02; convert `HyperLinkField` titles to TemplateFields with `<%#:`.
5. **Login throttling:** the current in-memory per IP+email backoff works (L12). Consider a per-account counter stored in the database so it survives restarts and covers attacks from many IPs. Fix the timing leak (BUG-07).
6. **Account lifecycle:** "Forgot password", re-verify on email change, expire unverified accounts (BUG-03, BUG-22).
7. **Security headers** in Web.config (BUG-17).
8. **Snapshot nutrition values** in saved plans (BUG-06), or say clearly in the report that plans are "live".
9. **Optimistic concurrency** for food and lesson edits, like the quiz editor's `Version` column (BUG-16).
10. **Student-side Delete/Rename for meal plans** (BUG-21), which strengthens the CRUD story for the member module.
11. **Clean the repo** before submission (BUG-19, BUG-26) and bring `CreateDatabase.sql` up to date with the migrations.
12. Add `overflow-wrap:anywhere` to content paragraphs (BUG-15), and Quizzes / Meal Builder links to the Student nav.

---

## 9. Test data created (please clean up)

All QA records are prefixed `QA_TEST_` / `qa_test_`. This table shows what is in `WAPP_G4` **after fix round 2 and its regression re-run** (queried 2026-11-01).

| Table | ID(s) | Value / description |
|---|---|---|
| Users | **1015** | `QA_TEST_ Student Two` / `qa_test_student2@example.com` / password `QaTest!2026pw` (Student, verified), the second student account. |
| Users | 1016, 1017, 1018 | QA accounts *removed by the user-delete tests*. These UserIDs are now gaps in the sequence. |
| FoodItems | 2002, 2005 | `QA_TEST_ Food A`, `QA_TEST_ XSS payload neutralised` (both used in QA plans). |
| LearningResources / Assessments / Categories / FoodCategories | — | **None left.** All QA lessons, quizzes and categories were removed by the delete tests. |
| MealPlans (+MealPlanItems) | 5002, 5004, 5005, 5006, 5007, 6005, 6006, 6007 | All owned by user 1015. |
| DiscussionPosts | 2, 4, 5, 8, 9, 10, 11, 12, 1004 | QA posts by user 1015 (the regression re-runs re-create some). |
| Comments | 3, 4, 1003 | QA replies by user 1015. |
| Submissions | 30 rows | User 1015 on real quizzes 1 and 2. |
| Enrollments | 3 rows | User 1015, lessons 1, 2 and 3 (Completed). |
| EmailVerificationCodes | 1 row | User 1015 (used). |
| **Schema changes (intended, keep)** | — | `Database/AddMealPlanItemNutrition.sql` (BUG-06) and `Database/AddDataIntegrityConstraints.sql` (BUG-23) were **run on WAPP_G4**. These are part of the fixes, not test data. || Files outside the repo | — | `%TEMP%\qa\` (pickup emails, screenshots, logs), `%TEMP%\qa\edge-profile`. Safe to delete. |
| Files in the repo | — | `/qa-tests/` (test scripts, results CSVs, running log), `TEST_REPORT.md`. Delete or keep as evidence. |

**Clean-up script** (QA has *not* run this). It deletes only rows owned by or named QA_TEST_, in FK order. Review it before running:

```sql
USE WAPP_G4;
SET XACT_ABORT ON; BEGIN TRANSACTION;
DECLARE @u VARCHAR(10) = (SELECT UserID FROM Users WHERE Email = N'qa_test_student2@example.com');
DELETE c FROM Comments c WHERE c.UserID = @u OR c.PostID IN (SELECT PostID FROM DiscussionPosts WHERE UserID = @u);
DELETE FROM DiscussionPosts WHERE UserID = @u;
DELETE i FROM MealPlanItems i JOIN MealPlans p ON p.MealPlanID = i.MealPlanID WHERE p.UserID = @u;
DELETE FROM MealPlans   WHERE UserID = @u;
DELETE FROM Submissions WHERE UserID = @u;
DELETE FROM Enrollments WHERE UserID = @u;
DELETE FROM Users       WHERE UserID = @u;                       -- EmailVerificationCodes cascade
DELETE q FROM Questions q JOIN Assessments a ON a.AssessmentID = q.AssessmentID WHERE a.Title LIKE N'QA[_]TEST[_]%';
DELETE FROM Assessments WHERE Title LIKE N'QA[_]TEST[_]%';
DELETE FROM LearningResources WHERE Title LIKE N'QA[_]TEST[_]%'; -- sections/blocks/media cascade
DELETE FROM FoodItems   WHERE FoodName LIKE N'QA[_]TEST[_]%';
COMMIT;
```
