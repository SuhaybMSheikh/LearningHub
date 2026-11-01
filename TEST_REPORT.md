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

---

## 3. Full test results (pre-fix baseline)

Every row below was recorded by the scripts in /qa-tests (raw data in qa-tests/results/phase2-results.csv). **Method** = EXECUTED (real HTTP request / DB check) or STATIC (code reading). Long values are shortened; the CSV has the full text.

| ID | Page | Scenario | Input | Expected | Actual | Status | Method |
|---|---|---|---|---|---|---|---|
| R01 | /Account/Register.aspx | Valid registration | QA_TEST_ Student Two / qa_test_student2@example.com | 302 to VerifyEmail, 1 row, unverified Student | HTTP 302 -> /Account/VerifyEmail.aspx?sent=1; DB: 1015\|Student\|0\|PBKDF2-SHA256$; before=0 | **PASS** | EXECUTED |
| R01b | /Account/VerifyEmail.aspx | Verify emailed code then sign in | code from pickup mail = 930451 | Verified, login 302 to Students/Dashboard | verify -> 302 /Account/Login.aspx?emailVerified=1; login -> 302 /Students/Dashboard.aspx | **PASS** | EXECUTED |
| R02 | /Account/Register.aspx | Same email registered twice | qa_test_student2@example.com | Friendly error, no new row | HTTP 200; msg='An account with that email already exists. Please sign in instead.'; rows=1; YSOD=False | **PASS** | EXECUTED |
| R03 | /Account/Register.aspx | Same email, different case | QA_TEST_STUDENT2@EXAMPLE.COM | Treated as duplicate | msg='An account with that email already exists. Please sign in instead.'; rows=1 | **PASS** | EXECUTED |
| R04 | /Account/Register.aspx | All fields empty (server-side, JS bypassed) | (empty) | Validation messages, nothing inserted | HTTP 200; msgs='Enter your full name. \| Enter your email address. \| Create a password. \| Confirm your password.'; users 10->10 | **PASS** | EXECUTED |
| R05.1 | /Account/Register.aspx | Invalid email format | abc | Rejected, no insert | HTTP 200; msg='Enter a valid email address.' | **PASS** | EXECUTED |
| R05.2 | /Account/Register.aspx | Invalid email format | a@ | Rejected, no insert | HTTP 200; msg='Enter a valid email address.' | **PASS** | EXECUTED |
| R05.3 | /Account/Register.aspx | Invalid email format | @b.com | Rejected, no insert | HTTP 200; msg='Enter a valid email address.' | **PASS** | EXECUTED |
| R05.4 | /Account/Register.aspx | Invalid email format | a b@c.com | Rejected, no insert | HTTP 200; msg='Enter a valid email address.' | **PASS** | EXECUTED |
| R05.5 | /Account/Register.aspx | Invalid email format | qa_test_a@b | Rejected, no insert | HTTP 200; msg='Enter a valid email address.' | **PASS** | EXECUTED |
| R05.6 | /Account/Register.aspx | Invalid email format | qa_test_x@@example.com | Rejected, no insert | HTTP 200; msg='Enter a valid email address.' | **PASS** | EXECUTED |
| R06 | /Account/Register.aspx | Password and confirm differ | QaTest!2026pw vs QaTest!2026px | Rejected | msg='Your passwords do not match.'; rows=0 | **PASS** | EXECUTED |
| R07.1 | /Account/Register.aspx | Password rule: 1 char | len=1 | Rejected with rule message, no crash | HTTP 200; msg='Your password must meet all the requirements above.'; YSOD=False | **PASS** | EXECUTED |
| R07.2 | /Account/Register.aspx | Password rule: 500 chars | len=500 | Rejected with rule message, no crash | HTTP 200; msg='Your password must meet all the requirements above.'; YSOD=False | **PASS** | EXECUTED |
| R07.3 | /Account/Register.aspx | Password rule: no symbol | len=12 | Rejected with rule message, no crash | HTTP 200; msg='Your password must meet all the requirements above.'; YSOD=False | **PASS** | EXECUTED |
| R07.4 | /Account/Register.aspx | Password rule: 129 chars | len=129 | Rejected with rule message, no crash | HTTP 200; msg='Your password must meet all the requirements above.'; YSOD=False | **PASS** | EXECUTED |
| R08.1 | /Account/Register.aspx | Name over 100 chars | 128-char name | Rejected gracefully | HTTP 200; msg='Use 2–100 characters for your name.'; YSOD=False | **PASS** | EXECUTED |
| R08.2 | /Account/Register.aspx | Email over 150 chars | 170-char email | Rejected gracefully, no SQL truncation error | HTTP 200; msg='Enter a valid email address of no more than 150 characters.'; YSOD=False | **PASS** | EXECUTED |
| R09 | /Account/Register.aspx | Name with apostrophe + unicode; mixed-case email | QA_TEST_ O'Brien Zoë 李小龍 / QA_TEST_Unicode@Example.com | Saved exactly, email lower-cased, displayed encoded | reg=302->/Account/VerifyEmail.aspx?sent=1; DB name match=EXACT\|qa_test_unicode@example.com; login with upper-case email -> /Students/Dashboard.aspx; dashboard raw HTML='QA_TEST_ O&#39;Brien Zo&#235; 李小龍' decodes equal=True | **PASS** | EXECUTED |
| R10 | /Account/Register.aspx | SQL injection strings in name/email/password | QA_TEST_' OR 1=1 -- / qa_test_sqli'--@example.com / '; DROP TABLE User… | Stored as plain text, exactly +1 row, Users table intact | HTTP 302 -> /Account/VerifyEmail.aspx?sent=1; users 10->11; stored='QA_TEST_' OR 1=1 -- \| qa_test_sqli'--@example.com \| Student'; YSOD=False | **PASS** | EXECUTED |
| R10.2 | /Account/Register.aspx | SQL injection as the email | ' OR 1=1 -- | Rejected as invalid email, no error | HTTP 200; msg='Enter a valid email address.'; YSOD=False | **PASS** | EXECUTED |
| R11 | /Account/Register.aspx | Script tag in name | QA_TEST_<script>alert(1)</script> | Encoded or rejected with a friendly message, never executed | HTTP 500; page title='A potentially dangerous Request.Form value was detected from the client (ctl00$MainContent$txtFullName=&quot;QA_TEST_&lt;script&gt;alert(1)&lt;/sc...&quot;).'; YSOD=True; rows=0 | **FAIL** | EXECUTED |
| R12 | /Account/Register.aspx | Leading/trailing whitespace in email | '  QA_TEST_Unicode@Example.com  ' | Trimmed or rejected | Rejected by RegularExpressionValidator (runs before server Trim): 'Enter a valid email address.' Message does not say the problem is whitespace. Browsers strip whitespace for type=email, so only affects scripted/non-browser posts. | **PASS** | EXECUTED |
| R13 | /Account/Register.aspx | Role tampering via extra form fields | Role=Admin, ctl00$MainContent$Role=Admin, ddlRole=Admin added to POST | Role stays Student | DB role = Student | **PASS** | EXECUTED |
| L01 | /Account/Login.aspx | Valid Student login | tp078889@mail.apu.edu.my | Redirect to /Students/Dashboard.aspx; role nav | 302 -> /Students/Dashboard.aspx; landing 200; nav=[About,Dashboard,Logout] | **PASS** | EXECUTED |
| L02 | /Account/Login.aspx | Valid Admin login | admin@learninghub.local | Redirect to /Admin/Dashboard.aspx; role nav | 302 -> /Admin/Dashboard.aspx; landing 200; nav=[Browse Lessons,About,Admin,Logout] | **PASS** | EXECUTED |
| L03 | /Account/Login.aspx | Wrong password for valid email | qa_test_student2@example.com / WrongPass!n | Generic error, not logged in | HTTP 200; msg='The email or password is incorrect.' | **PASS** | EXECUTED |
| L04 | /Account/Login.aspx | Non-existent email: same message | qa_test_nobodyN@example.com | Identical generic error | msg='The email or password is incorrect.' | **PASS** | EXECUTED |
| L04.t | /Account/Login.aspx | Non-existent email: response time (enumeration side channel) | 4 requests each | Similar response time | avg existing-email+wrong-pw=1648ms [1662,1616,1635,1680]; avg unknown-email=7ms [7,8,7,6] | **FAIL** | EXECUTED |
| L05 | /Account/Login.aspx | Empty email and password | (empty) | Validation messages, not logged in | HTTP 200; msgs='Enter your email address. \| Enter your password.' | **PASS** | EXECUTED |
| L06.1 | /Account/Login.aspx | SQL injection in login | email=' OR '1'='1 pw=' OR '1'='1 | Login fails, no error | HTTP 200 loc=; msg='Enter a valid email address.'; YSOD=False | **PASS** | EXECUTED |
| L06.2 | /Account/Login.aspx | SQL injection in login | email=admin@learninghub.local' -- pw=x | Login fails, no error | HTTP 200 loc=; msg='Enter a valid email address.'; YSOD=False | **PASS** | EXECUTED |
| L06.3 | /Account/Login.aspx | SQL injection in login | email=admin@learninghub.local pw=' OR '1'='1 | Login fails, no error | HTTP 200 loc=; msg='The email or password is incorrect.'; YSOD=False | **PASS** | EXECUTED |
| L07 | /Account/Login.aspx | Correct password, different case | QATEST!2026PW | Fails | HTTP 200 loc=; msg='The email or password is incorrect.' | **PASS** | EXECUTED |
| L08.1 | /Account/Login.aspx | Email in different case | TP078889@MAIL.APU.EDU.MY | Consistent (case-insensitive) login | 302 -> /Students/Dashboard.aspx | **PASS** | EXECUTED |
| L08.2 | /Account/Login.aspx | Email with surrounding spaces | '  tp078889@mail.apu.edu.my  ' | Defined, consistent behaviour | HTTP 200 loc=; msg='Enter a valid email address.' | **PASS** | EXECUTED |
| L09 | /Account/Login.aspx | Open Login/Register while logged in | Student session | Redirect to dashboard | Login -> 302 /Students/Dashboard.aspx; Register -> 302 /Students/Dashboard.aspx | **PASS** | EXECUTED |
| L10 | /Account/Logout.aspx | Logout then revisit protected URL | GET Logout, then GET /Students/MyMealPlans.aspx | Redirect to login; protected pages sent no-store | protected Cache-Control='no-store, no-cache' Pragma='no-cache'; logout -> 302 /Account/Login.aspx; revisit -> 302 /Account/Login.aspx; cookies left=[ASP.NET_SessionId] | **PASS** | EXECUTED |
| L11.1 | /Students/Dashboard.aspx | Session cookie lost, auth cookie kept (app pool recycle / session timeout) | only auth cookie sent | No crash; either re-hydrated or redirected | HTTP 200 loc=; YSOD=False | **PASS** | EXECUTED |
| L11.2 | /Students/Dashboard.aspx | Auth cookie cleared, session cookie kept | only ASP.NET_SessionId sent | Redirect to login (session alone is not enough) | HTTP 302 loc=/Account/Login.aspx | **PASS** | EXECUTED |
| L11.3 | /Students/Dashboard.aspx | No cookies at all (expired) | none | Redirect to login | HTTP 302 loc=/Account/Login.aspx | **PASS** | EXECUTED |
| L12 | /Account/Login.aspx | Rapid wrong passwords (throttle) | 6 wrong then correct, same IP | Some lockout/backoff (recommendation) | attempt msgs: Too many unsuccessful attempts. Please try again in five minutes.; correct pw afterwards -> loc= msg='Too many unsuccessful attempts. Please try again in five minutes.' | **PASS** | EXECUTED |
| L13 | /Account/Login.aspx | Login to unverified account | qa_test_sqli'--@example.com | Not logged in; sent to verify page | 302 -> /Account/VerifyEmail.aspx?recent=1 | **PASS** | EXECUTED |
| L14 | /Account/Login.aspx | Session ID rotated on login? / cookie flags | GET login, POST login | New session ID after login; HttpOnly+SameSite on cookies | sessionId changed=False; Set-Cookie: .LearningHub.Auth.IdRevision2; path=/; HttpOnly; SameSite=Lax | **FAIL** | EXECUTED |
| AZ-PB1 | /Admin/ManageUsers.aspx | Admin Delete-user postback sent with Student session | replayed Admin form, __EVENTARGUMENT=Delete$10 (QA_TEST_ user 1016) | Rejected; user not deleted | HTTP 302 -> /Students/Dashboard.aspx; user still exists=1 | **PASS** | EXECUTED |
| AZ-PB2 | /Admin/ManageUsers.aspx | Same Admin postback with no session (Guest) | replayed form, no cookies | Redirect to login; user not deleted | HTTP 302 -> /Account/Login.aspx; user still exists=1 | **PASS** | EXECUTED |
| AZ-PB3 | /Admin/AddIngredient.aspx | Insert-food postback from Student2 session | replayed Admin form | Rejected; no insert | HTTP 302 -> /Students/Dashboard.aspx; FoodItems 40 -> 40 | **PASS** | EXECUTED |
| AZ-URL1 | /admin/dashboard.aspx | Admin URL variation (case, slash, path info, encoding) | /admin/dashboard.aspx | No admin content for Guest/Student | Guest=302 /Account/Login.aspx; Student=302 /Students/Dashboard.aspx | **PASS** | EXECUTED |
| AZ-URL10 | /Admin/Dashboard.aspx. | Admin URL variation (case, slash, path info, encoding) | /Admin/Dashboard.aspx. | No admin content for Guest/Student | Guest=302 /Account/Login.aspx; Student=302 /Students/Dashboard.aspx | **PASS** | EXECUTED |
| AZ-URL11 | /admin/manageusers.aspx?x=1 | Admin URL variation (case, slash, path info, encoding) | /admin/manageusers.aspx?x=1 | No admin content for Guest/Student | Guest=302 /Account/Login.aspx; Student=302 /Students/Dashboard.aspx | **PASS** | EXECUTED |
| AZ-URL12 | /Students/../Admin/ManageUsers.aspx | Admin URL variation (case, slash, path info, encoding) | /Students/../Admin/ManageUsers.aspx | No admin content for Guest/Student | Guest=302 /Account/Login.aspx; Student=302 /Students/Dashboard.aspx | **PASS** | EXECUTED |
| AZ-URL13 | /Admin/ManageUsers.aspx;.css | Admin URL variation (case, slash, path info, encoding) | /Admin/ManageUsers.aspx;.css | No admin content for Guest/Student | Guest=404 ; Student=404 | **PASS** | EXECUTED |
| AZ-URL2 | /ADMIN/DASHBOARD.ASPX | Admin URL variation (case, slash, path info, encoding) | /ADMIN/DASHBOARD.ASPX | No admin content for Guest/Student | Guest=302 /Account/Login.aspx; Student=302 /Students/Dashboard.aspx | **PASS** | EXECUTED |
| AZ-URL3 | /Admin/Dashboard.aspx/ | Admin URL variation (case, slash, path info, encoding) | /Admin/Dashboard.aspx/ | No admin content for Guest/Student | Guest=302 /Account/Login.aspx; Student=302 /Students/Dashboard.aspx | **PASS** | EXECUTED |
| AZ-URL4 | /Admin/Dashboard.aspx/extra | Admin URL variation (case, slash, path info, encoding) | /Admin/Dashboard.aspx/extra | No admin content for Guest/Student | Guest=302 /Account/Login.aspx; Student=302 /Students/Dashboard.aspx | **PASS** | EXECUTED |
| AZ-URL5 | /Admin//Dashboard.aspx | Admin URL variation (case, slash, path info, encoding) | /Admin//Dashboard.aspx | No admin content for Guest/Student | Guest=302 /Account/Login.aspx; Student=302 /Students/Dashboard.aspx | **PASS** | EXECUTED |
| AZ-URL6 | /Admin/./Dashboard.aspx | Admin URL variation (case, slash, path info, encoding) | /Admin/./Dashboard.aspx | No admin content for Guest/Student | Guest=302 /Account/Login.aspx; Student=302 /Students/Dashboard.aspx | **PASS** | EXECUTED |
| AZ-URL7 | /Public/../Admin/Dashboard.aspx | Admin URL variation (case, slash, path info, encoding) | /Public/../Admin/Dashboard.aspx | No admin content for Guest/Student | Guest=302 /Account/Login.aspx; Student=302 /Students/Dashboard.aspx | **PASS** | EXECUTED |
| AZ-URL8 | /%41dmin/Dashboard.aspx | Admin URL variation (case, slash, path info, encoding) | /%41dmin/Dashboard.aspx | No admin content for Guest/Student | Guest=302 /Account/Login.aspx; Student=302 /Students/Dashboard.aspx | **PASS** | EXECUTED |
| AZ-URL9 | /Admin/Dashboard.aspx%20 | Admin URL variation (case, slash, path info, encoding) | /Admin/Dashboard.aspx%20 | No admin content for Guest/Student | Guest=404 ; Student=404 | **PASS** | EXECUTED |
| IDOR1 | /Students/MealPlanDetail.aspx | Owner opens own plan | Student1, MealPlanID=3002 | Plan shown | HTTP 200; name shown=True | **PASS** | EXECUTED |
| IDOR2 | /Students/MealPlanDetail.aspx | Student2 opens Student1's plan by ID | Student2, MealPlanID=3002 | Denied / not found | HTTP 200; leaked name=False; msg contains 'not found'=True | **PASS** | EXECUTED |
| IDOR3 | /Students/QuizResult.aspx | Student2 opens Student1's quiz submission by ID | Student2, SubmissionID=2002 | Result not found; no score shown | owner sees panel=True; other sees panel=False; other msg='Result not found'=True | **PASS** | EXECUTED |
| IDOR4 | /Students/MyMealPlans.aspx | List shows only own plans (new user) | Student2 | Empty state, no other users plans | contains Student1 plan=False; empty text=True | **PASS** | EXECUTED |
| IDOR5 | /Students/Dashboard.aspx | Dashboard shows only own activity | Student2 | Zero counts, no other data | contains Student1 plan=False; visible='Lessons completed: 0 Quizzes taken: 0 Average quiz score: No quizzes yet Saved meal plans: 0' | **PASS** | EXECUTED |
| IDOR6 | /Students/MyMealPlans.aspx | Edit/delete another student's plan | n/a | Denied | No edit/delete endpoint exists for students (see feature gap BUG on plan Update/Delete) | **N/A** | STATIC |
| PUB-About | /Public/About.aspx | Guest loads page with real data | GET | 200, content, no YSOD | HTTP 200; lesson cards=0; <title>='About'; YSOD=False | **PASS** | EXECUTED |
| PUB-Browse | /Public/Browse.aspx | Guest loads page with real data | GET | 200, content, no YSOD | HTTP 200; lesson cards=9; <title>='Browse Lessons'; YSOD=False | **PASS** | EXECUTED |
| PUB-Default | /Public/Default.aspx | Guest loads page with real data | GET | 200, content, no YSOD | HTTP 200; lesson cards=3; <title>='Home'; YSOD=False | **PASS** | EXECUTED |
| BR01 | /Public/Browse.aspx | Search: Empty search | '' | all lessons | HTTP 200; count=9; label='9 lesson(s) found.'; empty-panel=False; YSOD=False | **PASS** | EXECUTED |
| BR02 | /Public/Browse.aspx | Search: Percent wildcard | '%' | 0 results (literal %) — no lesson title contains % | HTTP 200; count=9; label='9 lesson(s) found.'; empty-panel=False; YSOD=False | **FAIL** | EXECUTED |
| BR03 | /Public/Browse.aspx | Search: Underscore wildcard | '_' | 0 results (literal _) | HTTP 200; count=9; label='9 lesson(s) found.'; empty-panel=False; YSOD=False | **FAIL** | EXECUTED |
| BR04 | /Public/Browse.aspx | Search: Apostrophe | ''' | no error | HTTP 200; count=0; label='0 lesson(s) found.'; empty-panel=True; YSOD=False | **PASS** | EXECUTED |
| BR05 | /Public/Browse.aspx | Search: Angle bracket (not a tag) | '< x' | no error | HTTP 200; count=0; label='0 lesson(s) found.'; empty-panel=True; YSOD=False | **PASS** | EXECUTED |
| BR06 | /Public/Browse.aspx | Search: HTML tag | '<b>' | friendly handling | HTTP 500; count=; label=''; empty-panel=False; YSOD=True | **FAIL** | EXECUTED |
| BR07 | /Public/Browse.aspx | Search: 100-char search | 'aaaaaaaaaa…' len=100 | no error, maybe 0 results | HTTP 200; count=0; label='0 lesson(s) found.'; empty-panel=True; YSOD=False | **PASS** | EXECUTED |
| BR08 | /Public/Browse.aspx | Search: 150-char search (over MaxLength, scripted) | 'aaaaaaaaaa…' len=150 | friendly message | HTTP 200; count=; label='Keep your search under 100 characters.'; empty-panel=False; YSOD=False | **PASS** | EXECUTED |
| BR09 | /Public/Browse.aspx | Search: No results | 'zzqqxxnotfound' | friendly no-results message | HTTP 200; count=0; label='0 lesson(s) found.'; empty-panel=True; YSOD=False | **PASS** | EXECUTED |
| BR10 | /Public/Browse.aspx | Search: Unicode | 'é李م' | no error | HTTP 200; count=0; label='0 lesson(s) found.'; empty-panel=True; YSOD=False | **PASS** | EXECUTED |
| BR11 | /Public/Browse.aspx | Search: SQL injection | '' OR 1=1 --' | treated as text, 0 results | HTTP 200; count=0; label='0 lesson(s) found.'; empty-panel=True; YSOD=False | **PASS** | EXECUTED |
| BR12 | /Public/Browse.aspx | Search: LIKE bracket pattern | '[a-z]' | literal match, 0 results | HTTP 200; count=9; label='9 lesson(s) found.'; empty-panel=False; YSOD=False | **FAIL** | EXECUTED |
| BR13 | /Public/Browse.aspx | Tampered category value not in list | ddlCategory=999999 | Friendly handling | HTTP 500; YSOD=True; first error line='Invalid postback or callback argument. &nbsp;Event validation is enabled using &lt;pages enableEventValidation=&quot;true&quot;/&gt; in configuration or &lt;%@ Page EnableEventValidation=&quo… | **FAIL** | EXECUTED |
| ID01 | /Public/ResourceDetail.aspx | Invalid IDs in ?ResourceID= (numeric / text / SQLi values) | '' abc -1 0 99999999999 2147483647 999999 1' OR '1'='1 1;DROP TABLE Us… | Friendly message/redirect, never a stack trace | ''->200 'abc'->200 '-1'->200 '0'->200 '99999999999'->200 '2147483647'->200 '999999'->200 '1' OR '1'='1'->200 '1;DROP TABLE Users'->200 '1.5'->200 '%00'->200 valid 1->200 | **PASS** | EXECUTED |
| ID01s | /Public/ResourceDetail.aspx | Invalid IDs in ?ResourceID= = <script> | <script> | Friendly error | HTTP 500 — HttpRequestValidationException (YSOD locally / generic error remotely) | **FAIL** | EXECUTED |
| ID02 | /Students/LessonViewer.aspx | Invalid IDs in ?LessonID= (numeric / text / SQLi values) | '' abc -1 0 99999999999 2147483647 999999 1' OR '1'='1 1;DROP TABLE Us… | Friendly message/redirect, never a stack trace | ''->200 'abc'->200 '-1'->200 '0'->200 '99999999999'->200 '2147483647'->200 '999999'->200 '1' OR '1'='1'->200 '1;DROP TABLE Users'->200 '1.5'->200 '%00'->200 valid 1->200 | **PASS** | EXECUTED |
| ID02s | /Students/LessonViewer.aspx | Invalid IDs in ?LessonID= = <script> | <script> | Friendly error | HTTP 500 — HttpRequestValidationException (YSOD locally / generic error remotely) | **FAIL** | EXECUTED |
| ID03 | /Students/Quiz.aspx | Invalid IDs in ?QuizID= (numeric / text / SQLi values) | '' abc -1 0 99999999999 2147483647 999999 1' OR '1'='1 1;DROP TABLE Us… | Friendly message/redirect, never a stack trace | ''->200 'abc'->200 '-1'->200 '0'->200 '99999999999'->200 '2147483647'->200 '999999'->200 '1' OR '1'='1'->200 '1;DROP TABLE Users'->200 '1.5'->200 '%00'->200 valid 1->200 | **PASS** | EXECUTED |
| ID03s | /Students/Quiz.aspx | Invalid IDs in ?QuizID= = <script> | <script> | Friendly error | HTTP 500 — HttpRequestValidationException (YSOD locally / generic error remotely) | **FAIL** | EXECUTED |
| ID04 | /Students/QuizResult.aspx | Invalid IDs in ?SubmissionID= (numeric / text / SQLi values) | '' abc -1 0 99999999999 2147483647 999999 1' OR '1'='1 1;DROP TABLE Us… | Friendly message/redirect, never a stack trace | ''->200 'abc'->200 '-1'->200 '0'->200 '99999999999'->200 '2147483647'->200 '999999'->200 '1' OR '1'='1'->200 '1;DROP TABLE Users'->200 '1.5'->200 '%00'->200 | **PASS** | EXECUTED |
| ID04s | /Students/QuizResult.aspx | Invalid IDs in ?SubmissionID= = <script> | <script> | Friendly error | HTTP 500 — HttpRequestValidationException (YSOD locally / generic error remotely) | **FAIL** | EXECUTED |
| ID05 | /Students/MealPlanDetail.aspx | Invalid IDs in ?MealPlanID= (numeric / text / SQLi values) | '' abc -1 0 99999999999 2147483647 999999 1' OR '1'='1 1;DROP TABLE Us… | Friendly message/redirect, never a stack trace | ''->200 'abc'->200 '-1'->200 '0'->200 '99999999999'->200 '2147483647'->200 '999999'->200 '1' OR '1'='1'->200 '1;DROP TABLE Users'->200 '1.5'->200 '%00'->200 | **PASS** | EXECUTED |
| ID05s | /Students/MealPlanDetail.aspx | Invalid IDs in ?MealPlanID= = <script> | <script> | Friendly error | HTTP 500 — HttpRequestValidationException (YSOD locally / generic error remotely) | **FAIL** | EXECUTED |
| ID06 | /Students/PostDetail.aspx | Invalid IDs in ?PostID= (numeric / text / SQLi values) | '' abc -1 0 99999999999 2147483647 999999 1' OR '1'='1 1;DROP TABLE Us… | Friendly message/redirect, never a stack trace | ''->200 'abc'->200 '-1'->200 '0'->200 '99999999999'->200 '2147483647'->200 '999999'->200 '1' OR '1'='1'->200 '1;DROP TABLE Users'->200 '1.5'->200 '%00'->200 | **PASS** | EXECUTED |
| ID06s | /Students/PostDetail.aspx | Invalid IDs in ?PostID= = <script> | <script> | Friendly error | HTTP 500 — HttpRequestValidationException (YSOD locally / generic error remotely) | **FAIL** | EXECUTED |
| ID07 | /Students/Discussion.aspx | Invalid IDs in ?LessonID= (numeric / text / SQLi values) | '' abc -1 0 99999999999 2147483647 999999 1' OR '1'='1 1;DROP TABLE Us… | Friendly message/redirect, never a stack trace | ''->200 'abc'->200 '-1'->200 '0'->200 '99999999999'->200 '2147483647'->200 '999999'->200 '1' OR '1'='1'->200 '1;DROP TABLE Users'->200 '1.5'->200 '%00'->200 valid 1->200 | **PASS** | EXECUTED |
| ID07s | /Students/Discussion.aspx | Invalid IDs in ?LessonID= = <script> | <script> | Friendly error | HTTP 500 — HttpRequestValidationException (YSOD locally / generic error remotely) | **FAIL** | EXECUTED |
| ID08 | /Admin/AddLesson.aspx | Invalid IDs in ?id= (numeric / text / SQLi values) | '' abc -1 0 99999999999 2147483647 999999 1' OR '1'='1 1;DROP TABLE Us… | Friendly message/redirect, never a stack trace | ''->200 'abc'->200 '-1'->200 '0'->200 '99999999999'->200 '2147483647'->200 '999999'->200 '1' OR '1'='1'->200 '1;DROP TABLE Users'->200 '1.5'->200 '%00'->200 valid 1->200 | **PASS** | EXECUTED |
| ID08s | /Admin/AddLesson.aspx | Invalid IDs in ?id= = <script> | <script> | Friendly error | HTTP 500 — HttpRequestValidationException (YSOD locally / generic error remotely) | **FAIL** | EXECUTED |
| ID09 | /Admin/AddQuiz.aspx | Invalid IDs in ?id= (numeric / text / SQLi values) | '' abc -1 0 99999999999 2147483647 999999 1' OR '1'='1 1;DROP TABLE Us… | Friendly message/redirect, never a stack trace | ''->200 'abc'->200 '-1'->200 '0'->200 '99999999999'->200 '2147483647'->200 '999999'->200 '1' OR '1'='1'->200 '1;DROP TABLE Users'->200 '1.5'->200 '%00'->200 valid 1->200 | **PASS** | EXECUTED |
| ID09s | /Admin/AddQuiz.aspx | Invalid IDs in ?id= = <script> | <script> | Friendly error | HTTP 500 — HttpRequestValidationException (YSOD locally / generic error remotely) | **FAIL** | EXECUTED |
| ID10 | /Admin/AddQuiz.aspx | Invalid IDs in ?LessonID= (numeric / text / SQLi values) | '' abc -1 0 99999999999 2147483647 999999 1' OR '1'='1 1;DROP TABLE Us… | Friendly message/redirect, never a stack trace | ''->200 'abc'->200 '-1'->200 '0'->200 '99999999999'->200 '2147483647'->200 '999999'->200 '1' OR '1'='1'->200 '1;DROP TABLE Users'->200 '1.5'->200 '%00'->200 valid 1->302 | **PASS** | EXECUTED |
| ID10s | /Admin/AddQuiz.aspx | Invalid IDs in ?LessonID= = <script> | <script> | Friendly error | HTTP 500 — HttpRequestValidationException (YSOD locally / generic error remotely) | **FAIL** | EXECUTED |
| ID11 | /Admin/AddIngredient.aspx | Invalid IDs in ?id= (numeric / text / SQLi values) | '' abc -1 0 99999999999 2147483647 999999 1' OR '1'='1 1;DROP TABLE Us… | Friendly message/redirect, never a stack trace | ''->200 'abc'->200 '-1'->200 '0'->200 '99999999999'->200 '2147483647'->200 '999999'->200 '1' OR '1'='1'->200 '1;DROP TABLE Users'->200 '1.5'->200 '%00'->200 valid 1->200 | **PASS** | EXECUTED |
| ID11s | /Admin/AddIngredient.aspx | Invalid IDs in ?id= = <script> | <script> | Friendly error | HTTP 500 — HttpRequestValidationException (YSOD locally / generic error remotely) | **FAIL** | EXECUTED |
| ID12 | /Admin/DiscussionDetail.aspx | Invalid IDs in ?id= (numeric / text / SQLi values) | '' abc -1 0 99999999999 2147483647 999999 1' OR '1'='1 1;DROP TABLE Us… | Friendly message/redirect, never a stack trace | ''->200 'abc'->200 '-1'->200 '0'->200 '99999999999'->200 '2147483647'->200 '999999'->200 '1' OR '1'='1'->200 '1;DROP TABLE Users'->200 '1.5'->200 '%00'->200 | **PASS** | EXECUTED |
| ID12s | /Admin/DiscussionDetail.aspx | Invalid IDs in ?id= = <script> | <script> | Friendly error | HTTP 500 — HttpRequestValidationException (YSOD locally / generic error remotely) | **FAIL** | EXECUTED |
| RD01 | /Public/ResourceDetail.aspx | Non-existent lesson | ResourceID=999999 | 'Lesson not found.' | msg='Lesson not found.' | **PASS** | EXECUTED |
| RD02 | /Public/ResourceDetail.aspx | Missing ID | (none) | Friendly prompt | msg='Choose a lesson from Browse Lessons.' | **PASS** | EXECUTED |
| RD03 | /Public/ResourceDetail.aspx | Guest sees locked preview only | ResourceID=1 | Preview (partial) + sign-in prompt; no Read-full-lesson button | description len=372; preview len=189; guest prompt=True; hlReadLesson rendered=False | **PASS** | EXECUTED |
| RD04 | /Public/ResourceDetail.aspx | Student sees Read-full-lesson link | ResourceID=1 | Read button shown, guest prompt hidden | guest prompt=False; read button=True | **PASS** | EXECUTED |
| RD05 | /Students/LessonViewer.aspx | Guest requests full lesson directly (locked content bypass) | LessonID=1, no session | Redirect to login | HTTP 302 -> /Account/Login.aspx | **PASS** | EXECUTED |
| MB01 | /Students/MealBuilder.aspx | Empty plate (new session) | GET | 0 totals, 0% bars, cutting board, no errors | cal=0 items=0 ingredients servings=0 servings img=../Content/Images/MealBuilder/cutting-board.png proteinBar=0% dv='0% calories, 0% protein, 0% carbs, and 0% fat.' | **PASS** | EXECUTED |
| MB02 | /Students/MealBuilder.aspx | Add main ingredient before a base (disabled button posted directly) | __EVENTTARGET=ctl00$MainContent$rptSections$ctl01$rptFoods$ctl05$btnAd… | Rejected server-side, plate unchanged | HTTP 500; msg=''; plate=''; YSOD=True | **FAIL** | EXECUTED |
| MB03 | /Students/MealBuilder.aspx | Add a base (White rice) | click Use as base | Base on plate, plate image, main section unlocked | msg='Base added. Your meal is served on a plate. Now add your main ingredients.'; plate='White rice, cooked x1'; img=../Content/Images/MealBuilder/plate-light.png | **PASS** | EXECUTED |
| MB04 | /Students/MealBuilder.aspx | Add the same food twice | Chicken breast x2 clicks | Merged into one row with 2 servings | msg='Another serving was added.'; plate='White rice, cooked x1; Chicken breast, roasted x2'; items=2 ingredients | **PASS** | EXECUTED |
| MB05 | /Students/MealBuilder.aspx | Totals verified by hand (3 foods) | Rice 1 (130/2.69/28.17/0.28) + Chicken 2 (165/31.02/0/3.57) + Avocado … | cal=620 pro=66.73 carb=36.7 fat=22.08; DV '31% calories, 133% protein, 13% carbs… | cal=620 pro=66.73 carb=36.7 fat=22.08; DV '31% calories, 133% protein, 13% carbs, and 28% fat.'; proteinBar=100%; items=3 ingredients; servings=4 servings | **PASS** | EXECUTED |
| MB06 | /Students/MealBuilder.aspx | Increase, decrease, remove | avocado +1, chicken -1, remove avocado | Plate updates each time; totals follow | after +: 'White rice, cooked x1; Avocado, raw x2; Chicken breast, roasted x2' \| after -: 'White rice, cooked x1; Avocado, raw x2; Chicken breast, roasted x1' \| after remove: 'White rice, cooked x1; Chicken breast, roasted x1' ca… | **PASS** | EXECUTED |
| MB07 | /Students/MealBuilder.aspx | Decrease a 1-serving item | chicken x1 -> minus | Row removed (never 0 or negative servings) | plate='White rice, cooked x1' msg='Ingredient removed from your meal.' | **PASS** | EXECUTED |
| MB08 | /Students/MealBuilder.aspx | Swap base (rice -> oatmeal) | click Swap to this base | Old base removed, bowl image | plate='Oatmeal, cooked with water x1' img=../Content/Images/MealBuilder/bowl-light.png msg='Base swapped. Your meal is now served in a bowl.' | **PASS** | EXECUTED |
| MB09 | /Students/MealBuilder.aspx | Servings upper bound + very large totals | 101 clicks on + for olive oil (884 kcal/100 g fat) | Capped at 100 servings with message; bars capped at 100%; no overflow/NaN | plate='Oatmeal, cooked with water x1; Olive oil x100' msg='One ingredient cannot exceed 100 servings.' cal=88471 fat=10001.52 fatBar=100% fatPct=12822% | **PASS** | EXECUTED |
| MB10 | /Students/MealBuilder.aspx | Servings typed by user (0, -1, 0.5, abc, 1e10) | n/a | Validated | No free-text servings input exists: servings change only via +/- buttons, held server-side in Session (whole numbers 1-100). Fractional servings (0.5) cannot be expressed. | **N/A** | EXECUTED |
| MB11 | /Students/MealBuilder.aspx | Save plan: Empty name | '' | Friendly message, nothing saved | HTTP 200; msg='Enter a meal name between 3 and 150 characters.'; plans 1->1; YSOD=False | **PASS** | EXECUTED |
| MB12 | /Students/MealBuilder.aspx | Save plan: 2-char name | 'QA' | Friendly message, nothing saved | HTTP 200; msg='Enter a meal name between 3 and 150 characters.'; plans 1->1; YSOD=False | **PASS** | EXECUTED |
| MB13 | /Students/MealBuilder.aspx | Save plan: 158-char name (scripted, over MaxLength) | 'QA_TEST_xxxxxxxxxxxx…' | Friendly message, nothing saved | HTTP 200; msg='Enter a meal name between 3 and 150 characters.'; plans 1->1; YSOD=False | **PASS** | EXECUTED |
| MB14 | /Students/MealBuilder.aspx | Save plan: HTML in name | 'QA_TEST_<b>plan</b>' | Friendly message, nothing saved | HTTP 500; msg=''; plans 1->1; YSOD=True | **FAIL** | EXECUTED |
| MB15 | /Students/MealBuilder.aspx | Save valid plan (apostrophes, unicode, SQL text in name) | QA_TEST_ O'Brien's plan Zoë '; DROP TABLE MealPlans;-- | Saved once; PRG redirect to detail; detail totals = builder totals (71+165=236) | 302 -> /Students/MealPlanDetail.aspx?MealPlanID=5002; plans 1->2; name=EXACT; items=[Chicken breast, roasted x1, Oatmeal, cooked with water x1]; detail kcal=236; encoded on page=True | **PASS** | EXECUTED |
| MB16 | /Students/MealBuilder.aspx | Re-submit Save after a successful save (refresh / back+resubmit) | same POST again | No duplicate plan | plans 2->2; msg='Pick a base from step 1 before saving.' | **PASS** | EXECUTED |
| MB17 | /Students/MealBuilder.aspx | Double-click Save (2 simultaneous POSTs) | same form posted twice concurrently | Exactly one plan saved | responses 302/200; plans 2->3 | **PASS** | EXECUTED |
| MB18 | /Students/MealBuilder.aspx | Save an empty plate | name ok, no foods | Rejected with message | msg='Pick a base from step 1 before saving.'; plans 3->3 | **PASS** | EXECUTED |
| MB19 | /Students/MealBuilder.aspx | Duplicate plan name | second save with an existing name | Defined behaviour | Allowed by design (no uniqueness check in code or schema); MB17 + MB15 show distinct names, code path identical | **INFO** | STATIC |
| QZ01 | /Students/Quiz.aspx?QuizID=1 | Submit with no answers | none selected | 'Answer every question', nothing saved | HTTP 200; msg='Answer every question before submitting.'; submissions 0->0 | **PASS** | EXECUTED |
| QZ02 | /Students/Quiz.aspx?QuizID=1 | Partial answers (1 of 3) | Q1=True | Rejected, nothing saved | msg='Answer every question before submitting.'; submissions 0->0 | **PASS** | EXECUTED |
| QZ03 | /Students/Quiz.aspx?QuizID=1 | All correct | True,False,True | 100% | 302 -> /Students/QuizResult.aspx?SubmissionID=3002; score=100%; submissions 0->1 | **PASS** | EXECUTED |
| QZ04 | /Students/Quiz.aspx?QuizID=1 | All wrong | each answer flipped | 0% | score=0% | **PASS** | EXECUTED |
| QZ05 | /Students/Quiz.aspx?QuizID=1 | 2 of 3 correct (rounding) | 2 right, 1 wrong | 67% (66.67 rounded half-away-from-zero) | score=67% | **PASS** | EXECUTED |
| QZ06 | /Students/Quiz.aspx?QuizID=1 | 1 of 3 correct | 1 right | 33% | score=33% | **PASS** | EXECUTED |
| QZ07 | /Students/Quiz.aspx?QuizID=1 | Tampered answer value | Q1='Maybe' | Rejected, nothing saved, friendly | HTTP 200; YSOD=False; submissions 4->4 | **PASS** | EXECUTED |
| QZ08 | /Students/QuizResult.aspx | Refresh result page after submit | GET result x2 | No new submissions (Post-Redirect-Get) | submissions 5->5 | **PASS** | EXECUTED |
| QZ09 | /Students/Quiz.aspx?QuizID=1 | Double-click Submit (2 concurrent identical POSTs) | same form twice | One submission | responses 302/302; submissions 5->7 | **FAIL** | EXECUTED |
| QZ10 | /Students/Quiz.aspx?QuizID=1 | Resubmit an old quiz form (Back then Submit again) | same viewstate re-posted | Defined behaviour (multiple attempts allowed?) | submissions 7->8; unlimited attempts are allowed by design and every attempt is listed | **INFO** | EXECUTED |
| QZ11 | /Students/Quiz.aspx?QuizID=2 | Quiz-1 form posted to QuizID=2 | tampered URL | Rejected or scored against quiz 2 questions only | HTTP 302 -> /Students/QuizResult.aspx?SubmissionID=3010; quiz-2 submissions 0->1 (answers are re-read from quiz 2 server-side, so the score is genuine for quiz 2) | **INFO** | EXECUTED |
| QZ12 | /Students/Quiz.aspx?QuizID=999999 | Quiz form posted to non-existent quiz | tampered URL | Friendly, nothing saved | HTTP 200; msg='This quiz changed. Reload it and try again.'; YSOD=False | **PASS** | EXECUTED |
| QZ13 | /Students/Dashboard.aspx | Dashboard quiz count and average match DB | Student2 after quiz tests | count=9, avg=74.1% | UI count=9 avg=74.1% | **PASS** | EXECUTED |
| LV01 | /Students/LessonViewer.aspx | Open a lesson | LessonID=1 | Title, content, quiz + discussion links, Mark complete | title shown=True; quiz link=True; discuss link=True; complete btn=True | **PASS** | EXECUTED |
| LV02 | /Students/LessonViewer.aspx | Mark lesson complete | click button | PRG redirect; status Completed; 1 Enrollments row | 302 -> /Students/LessonViewer.aspx?LessonID=1; progress='Completed'; rows=1; button hidden=True | **PASS** | EXECUTED |
| LV03 | /Students/LessonViewer.aspx | Replay Mark-complete POST | old form re-posted | No duplicate row | HTTP 302; rows=1 | **PASS** | EXECUTED |
| LV04 | /Students/LessonViewer.aspx | Mark-complete posted for a non-existent lesson (tampered URL / lesson deleted meanwhile) | form of LessonID=2 posted to LessonID=999999 | Friendly message, no crash | HTTP 500; YSOD=True; exception='The INSERT statement conflicted with the FOREIGN KEY constraint &quot;FK__Enrollmen__Resou__4316F928&quot;. Th' | **FAIL** | EXECUTED |
| LV05 | /Students/Dashboard.aspx | Completed lesson reflected on dashboard | after LV02 | Lessons completed: 1; lesson listed | completed='1'; listed=True | **PASS** | EXECUTED |
| DS01 | /Students/Discussion.aspx | Post without choosing a lesson | All lessons + text | Message, nothing saved | msg='Choose a lesson and write 10–2000 characters.'; posts 0->0 | **PASS** | EXECUTED |
| DS02 | /Students/Discussion.aspx | Post too short (<10 chars) | 'QA_TEST' | Message, nothing saved | msg='Choose a lesson and write 10–2000 characters.'; posts 0->0 | **PASS** | EXECUTED |
| DS03 | /Students/Discussion.aspx | Post over 2000 chars (scripted) | 2003 chars | Message, nothing saved | msg='Choose a lesson and write 10–2000 characters.'; posts 0->0 | **PASS** | EXECUTED |
| DS04 | /Students/Discussion.aspx | Whitespace-only post | '   ' | Message, nothing saved | msg='Choose a lesson and write 10–2000 characters.'; posts 0->0 | **PASS** | EXECUTED |
| DS05 | /Students/Discussion.aspx | HTML tag in post | '<b>love</b>' | Encoded or friendly rejection | HTTP 500; YSOD=True; posts 0->0 | **FAIL** | EXECUTED |
| DS06 | /Students/Discussion.aspx | Valid post with apostrophes, &, quotes, <3, unicode, emoji, SQL text | QA_TEST_ post: O'Brien & "quotes" <3 > 2 李 😀 '; DROP TABLE Discussion… | Saved exactly; shown HTML-encoded to other students | stored exactly=True (emoji surrogate pair intact=True); PostDetail as Student1 HTML-encoded=True; table intact; identical rows now=2 (2nd from DS07 refresh) | **PASS** | EXECUTED |
| DS07 | /Students/Discussion.aspx | Refresh after posting (browser re-sends the POST) | identical POST re-sent | No duplicate (Post-Redirect-Get) | first POST returned HTTP 200 (no redirect); re-send -> HTTP 200; posts 1->2 | **FAIL** | EXECUTED |
| DS08 | /Students/PostDetail.aspx | Reply too short | 'a' | Message, nothing saved | msg='Write a reply of 2–1000 characters.'; replies 0->0 | **PASS** | EXECUTED |
| DS09 | /Students/PostDetail.aspx | Valid reply (by QA student on own thread) | 'QA_TEST_ reply & <3' | PRG redirect; reply listed encoded | 302 -> /Students/PostDetail.aspx?PostID=2; replies 0->1; encoded shown=True | **PASS** | EXECUTED |
| DS10 | /Students/PostDetail.aspx | Reply posted to non-existent post (tampered URL) | PostID=999999 | Friendly message, nothing saved | HTTP 200; msg='Post not found.'; YSOD=False | **PASS** | EXECUTED |
| DS11 | /Students/Discussion.aspx | Other students see the post in the list (encoded preview) | Student1, LessonID=1 | Listed, encoded, reply count | listed=True; edit/delete own post controls present=False | **PASS** | EXECUTED |
| PR01 | /Account/Profile.aspx | Profile loads own data | Student2 | Own name/email, verified status | name field has QA_TEST_ Student Two=True; status='Verified' | **PASS** | EXECUTED |
| PR02 | /Account/Profile.aspx | Change email to another user's email (different case) | tp078889@mail.apu.edu.my (stored upper-case) | Rejected | msg='That email is already used by another account.'; row=QA_TEST_ Student Two\|qa_test_student2@example.com\|1 | **PASS** | EXECUTED |
| PR03 | /Account/Profile.aspx | Change email to a new, unverified address | qa_test_changed@example.com | New address must be re-verified (IsEmailVerified=0 or confirmation email) | msg='Profile saved.'; row after=QA_TEST_ Student Two\|qa_test_changed@example.com\|1; verification emails sent to new address=0 | **FAIL** | EXECUTED |
| PR04 | /Account/Profile.aspx | Name with no letters (Register rejects this) | '12' | Same rule as Register (needs a letter) | msg='Profile saved.'; row=12\|qa_test_changed@example.com\|1 | **FAIL** | EXECUTED |
| PR05 | /Account/Profile.aspx | HTML in name | 'QA_TEST_ <i>x</i>' | Friendly rejection | HTTP 500; YSOD=True | **FAIL** | EXECUTED |
| PR06 | /Account/Profile.aspx | Name over 100 chars (scripted) | 103 chars | Rejected | msg='Use a name of 2–100 characters and a valid email address.'; YSOD=False | **PASS** | EXECUTED |
| AF01 | /Admin/AddIngredient.aspx | Insert valid ingredient | QA_TEST_ Food A 100/10/5/2 | Saved, redirect to list | HTTP 302 /Admin/ManageFood.aspx?saved=1; msg=''; foods 40->41; YSOD=False | **PASS** | EXECUTED |
| AF02 | /Admin/AddIngredient.aspx | All fields empty | (empty) | Validation messages, nothing saved | HTTP 200 ; msg=''; foods 41->41; YSOD=False | **PASS** | EXECUTED |
| AF03 | /Admin/AddIngredient.aspx | Whitespace-only name | '     ' | Rejected | HTTP 200 ; msg=''; foods 41->41; YSOD=False | **PASS** | EXECUTED |
| AF04 | /Admin/AddIngredient.aspx | Name over 150 chars (scripted) | 158 chars | Rejected, no SQL truncation | HTTP 200 ; msg='Choose a category, enter a name and serving, and use nonnegative nutrition numbers with up to two decimal places.'; foods 41->41; YSOD=False | **PASS** | EXECUTED |
| AF05.1 | /Admin/AddIngredient.aspx | Invalid calories value | calories='-1' | Rejected with message | HTTP 200 ; msg='Choose a category, enter a name and serving, and use nonnegative nutrition numbers with up to two decimal places.'; foods 41->41; YSOD=False | **PASS** | EXECUTED |
| AF05.2 | /Admin/AddIngredient.aspx | Invalid calories value | calories='abc' | Rejected with message | HTTP 200 ; msg='Choose a category, enter a name and serving, and use nonnegative nutrition numbers with up to two decimal places.'; foods 41->41; YSOD=False | **PASS** | EXECUTED |
| AF05.3 | /Admin/AddIngredient.aspx | Invalid calories value | calories='1.555' | Rejected with message | HTTP 200 ; msg='Choose a category, enter a name and serving, and use nonnegative nutrition numbers with up to two decimal places.'; foods 41->41; YSOD=False | **PASS** | EXECUTED |
| AF05.4 | /Admin/AddIngredient.aspx | Invalid calories value | calories='99999999' | Rejected with message | HTTP 200 ; msg='Choose a category, enter a name and serving, and use nonnegative nutrition numbers with up to two decimal places.'; foods 41->41; YSOD=False | **PASS** | EXECUTED |
| AF05.5 | /Admin/AddIngredient.aspx | Invalid calories value | calories='1e10' | Rejected with message | HTTP 200 ; msg='Choose a category, enter a name and serving, and use nonnegative nutrition numbers with up to two decimal places.'; foods 41->41; YSOD=False | **PASS** | EXECUTED |
| AF05.6 | /Admin/AddIngredient.aspx | Invalid calories value | calories='1,5' | Rejected with message | HTTP 200 ; msg='Choose a category, enter a name and serving, and use nonnegative nutrition numbers with up to two decimal places.'; foods 41->41; YSOD=False | **PASS** | EXECUTED |
| AF05.7 | /Admin/AddIngredient.aspx | Invalid calories value | calories=' ' | Rejected with message | HTTP 200 ; msg='Choose a category, enter a name and serving, and use nonnegative nutrition numbers with up to two decimal places.'; foods 41->41; YSOD=False | **PASS** | EXECUTED |
| AF05.8 | /Admin/AddIngredient.aspx | Invalid calories value | calories='10001' | Rejected with message | HTTP 200 ; msg='Choose a category, enter a name and serving, and use nonnegative nutrition numbers with up to two decimal places.'; foods 41->41; YSOD=False | **PASS** | EXECUTED |
| AF06 | /Admin/AddIngredient.aspx | Zero nutrition values | 0/0/0/0 | Accepted (water etc.) | HTTP 302 /Admin/ManageFood.aspx?saved=1; msg=''; foods 41->42; YSOD=False | **PASS** | EXECUTED |
| AF07 | /Admin/AddIngredient.aspx | Boundary/decimal values | 10000 / 0.5 / 999.99 / 1000 | Accepted | HTTP 302 /Admin/ManageFood.aspx?saved=1; msg=''; foods 42->43; YSOD=False | **PASS** | EXECUTED |
| AF08 | /Admin/AddIngredient.aspx | Duplicate name in same category (different case) | qa_test_ food a | 'already exists' | HTTP 200 ; msg='That ingredient already exists in this category.'; foods 43->43; YSOD=False | **PASS** | EXECUTED |
| AF09 | /Admin/AddIngredient.aspx | HTML in name | QA_TEST_ <b>bold</b> | Encoded or friendly rejection | HTTP 500 ; msg=''; foods 43->43; YSOD=True | **FAIL** | EXECUTED |
| AF10 | /Admin/AddIngredient.aspx | Base section without Served-in | section=1, servedIn empty | Rejected | HTTP 200 ; msg='Choose whether this base is served on a plate, in a bowl or as a sandwich.'; foods 43->43; YSOD=False | **PASS** | EXECUTED |
| AF11 | /Admin/AddIngredient.aspx | Tampered category id | ddlCategory=999999 | Friendly rejection | HTTP 500 ; msg=''; foods 43->43; YSOD=True | **FAIL** | EXECUTED |
| AF12 | /Admin/AddIngredient.aspx | Apostrophes + attribute-injection payload in name | QA_TEST_ Hershey's x' onmouseover='alert(document.domain)' data-x=' | Saved as text; must be encoded wherever shown | HTTP 302 /Admin/ManageFood.aspx?saved=1; msg=''; foods 43->44; YSOD=False | **PASS** | EXECUTED |
| XSS01 | /Students/MealBuilder.aspx:146 | Stored XSS: Admin food name rendered in plate row attribute | QA_TEST_ Hershey's x' onmouseover='alert(document.domain)' data-x=' | Encoded (no new attribute created) | rendered: aria-label='Servings of QA_TEST_ Hershey's x' onmouseover='alert(document.domain)' data-x=''> | **FAIL** | EXECUTED |
| XSS02 | /Students/MealBuilder.aspx (cards) | Same name in ingredient card text / data-search / aria-label (server control) | QA_TEST_ Hershey's x' onmouseover='alert(document.domain)' data-x=' | Encoded | samples: Hershey&#39;s x&#39; onmouseover=&#39;alert(document.domain)&#39; d \|\| Hershey&#39;s x&#39; onmouseover=&#39;alert(document.domain)&#39; d \|\| Hershey&#39;s x&#39; onmouseover=&#39;alert(document.domain)&#39; d | **PASS** | EXECUTED |
| XSS03 | /Admin/ManageFood.aspx | Payload food in Admin list | QA_TEST_ Hershey's x' onmouseover='alert(document.domain)' data-x=' | Encoded | encoded in grid=True | **PASS** | EXECUTED |
| AU01 | /Admin/AddIngredient.aspx?id= | Edit ingredient (valid) | QA_TEST_ Food A calories 100 -> 300 | Saved | HTTP 302 /Admin/ManageFood.aspx?saved=1; DB calories=300.00 | **PASS** | EXECUTED |
| AU02 | /Students/MealPlanDetail.aspx | Food edited after it was saved in a plan | /Students/MealPlanDetail.aspx?MealPlanID=5004 | Defined behaviour; plan history preserved or clearly labelled | plan kcal before edit=280, after edit=480 (saved plan silently changes; page says 'Current totals') | **FAIL** | EXECUTED |
| AU03 | /Admin/AddIngredient.aspx?id= | Edit to an invalid value | calories=-5 | Rejected, value unchanged | msg='Choose a category, enter a name and serving, and use nonnegative nutrition numbers with up to two decimal places.'; DB calories=300.00 | **PASS** | EXECUTED |
| AU04 | /Admin/AddIngredient.aspx?id=99999999 | Edit non-existent ingredient | id=99999999 | 'Ingredient not found', save disabled | msg='Ingredient not found.'; save disabled=True | **PASS** | EXECUTED |
| AU05 | /Admin/AddIngredient.aspx?id=2004 | Save an edit after the record was deleted in another tab | edit form open, row deleted, then Save | 'no longer exists', nothing re-created | HTTP 200; msg='Ingredient no longer exists.'; foods 42->42 | **PASS** | EXECUTED |
| AD01 | /Admin/ManageFood.aspx | Delete ingredient used in a saved plan | QA_TEST_ Food A | Blocked with friendly message | msg='This food is used in a saved meal plan. Edit it instead of deleting it.'; foods 44->44 | **PASS** | EXECUTED |
| AD02 | /Admin/ManageFood.aspx | Delete unused ingredient | QA_TEST_ Zero Food | Deleted, confirm prompt present | msg='Ingredient deleted.'; foods 44->43; confirm-prompt=True | **PASS** | EXECUTED |
| AD03 | /Admin/ManageFood.aspx | Delete the same ingredient twice (stale page) | replay delete postback | Friendly "already deleted", nothing else deleted | HTTP 200; nothing deleted (foods 43->43) but message says 'Ingredient deleted.' — misleading (rows affected not checked) | **PASS** | EXECUTED |
| AD-DASH | /Admin/Dashboard.aspx | Stats match direct SQL counts | Users\|Lessons\|Quizzes\|Ingredients\|Submissions\|Plans\|Posts | 10\|11\|10\|42\|15\|4\|1 | UI=10\|11\|10\|42\|15\|4\|1 | **PASS** | EXECUTED |
| AD-DASH2 | /Admin/Dashboard.aspx | Most-used foods table matches SQL | top 5 | White rice, cooked=3/3; Chicken breast, roasted=2/2; Broccoli, raw=1/1; Cheddar … | White rice, cooked=3/3; Chicken breast, roasted=2/2; Broccoli, raw=1/1; Cheddar cheese=1/1; Oatmeal, cooked with water=1/1 | **PASS** | EXECUTED |
| AL01 | /Admin/AddLesson.aspx | Insert valid lesson (1 text section) | QA_TEST_ Lesson One | Saved, redirect | HTTP 302 /Admin/ManageResources.aspx?saved=1; lessons 9->10 | **PASS** | EXECUTED |
| AL02 | /Admin/AddLesson.aspx | Empty title | '' | Message, nothing saved | msg='Lesson title must contain 3-150 characters. Re-select new uploads before saving again.'; lessons 10->10 | **PASS** | EXECUTED |
| AL03 | /Admin/AddLesson.aspx | Title over 150 chars (scripted) | 158 chars | Message, nothing saved | msg='Lesson title must contain 3-150 characters. Re-select new uploads before saving again.'; lessons 10->10 | **PASS** | EXECUTED |
| AL04 | /Admin/AddLesson.aspx | Lesson with zero sections | sectionOrder empty | Clear message | msg='Invalid section order. Re-select new uploads before saving again.'; lessons 10->10 | **FAIL** | EXECUTED |
| AL05 | /Admin/AddLesson.aspx | 31 sections (over limit) — message text | 31 sections | Readable message | msg='Use 1â€“30 sections. Re-select new uploads before saving again.'; lessons 10->10 | **FAIL** | EXECUTED |
| AL06 | /Admin/AddLesson.aspx | HTML in title | '<i>html</i>' | Friendly rejection | HTTP 500; YSOD=True; lessons 10->10 | **FAIL** | EXECUTED |
| AL07 | /Admin/AddLesson.aspx | Text block over 20,000 chars | 20,001 chars | Message, nothing saved | msg='Text blocks need 1-20,000 characters. Re-select new uploads before saving again.'; lessons 10->10 | **PASS** | EXECUTED |
| AL08 | /Admin/AddLesson.aspx | Lesson with 20,000-char unbroken text | 20,000 chars | Saved | HTTP 302 /Admin/ManageResources.aspx?saved=1; lessons 10->11 | **PASS** | EXECUTED |
| AL09 | /Students/LessonViewer.aspx | Student views 20,000-char lesson | LessonID=2003 | All text shown; page loads | HTTP 200; full text present=True; size=60089 bytes | **PASS** | EXECUTED |
| AL10 | /Students/LessonViewer.aspx | Lesson with no quiz | LessonID=2002 | No quiz link; discussion link shown | quiz link visible=False; section shown=True | **PASS** | EXECUTED |
| AL11 | /Admin/AddLesson.aspx?id= | Edit lesson | title -> (edited) | Saved | HTTP 302; DB title=QA_TEST_ Lesson One (edited) | **PASS** | EXECUTED |
| AQ01 | /Admin/AddQuiz.aspx | Quiz with zero questions | 0 questions | Message, nothing saved | msg='Add 1-100 questions.'; quizzes 9->9 | **PASS** | EXECUTED |
| AQ02 | /Admin/AddQuiz.aspx | Multiple choice with 1 option | 1 option | Message | msg='Question 1: enter 2-6 different options, one per line, up to 300 characters each.'; quizzes 9->9 | **PASS** | EXECUTED |
| AQ03 | /Admin/AddQuiz.aspx | Correct option number out of range | answer=3 of 2 | Message | msg='Question 1: choose the correct option number.' | **PASS** | EXECUTED |
| AQ04 | /Admin/AddQuiz.aspx | True/False with invalid answer | answer='Maybe' | Message | msg='Question 1: choose True or False.' | **PASS** | EXECUTED |
| AQ05 | /Admin/AddQuiz.aspx | Create quiz: TF + MCQ + short answer | 3 questions | Saved | HTTP 302 /Admin/ManageResources.aspx?quizSaved=1; quizzes 9->10; id=1002 | **PASS** | EXECUTED |
| AQ06 | /Admin/AddQuiz.aspx?LessonID= | Add a second quiz to the same lesson | LessonID=2003 | Redirect to existing quiz | HTTP 302 -> /Admin/AddQuiz.aspx?id=1002 | **PASS** | EXECUTED |
| AQ07 | /Students/Quiz.aspx?QuizID=1002 | Student: MCQ + short answer (case/spaces ignored) | True / option 2 / '  fAT  ' | 100% | score=100%; options rendered=3 | **PASS** | EXECUTED |
| AQ08 | /Students/Quiz.aspx?QuizID=1002 | Quiz edited by Admin while student is answering | student submits stale form after Admin save (browser-style: disabled l… | 'quiz changed' message, nothing saved | admin save -> 302 /Admin/ManageResources.aspx?quizSaved=1; student HTTP 200; msg='This quiz changed or was deleted. Reload it before submitting.'; submissions 2->2 | **PASS** | EXECUTED |
| AQ09 | /Admin/AddQuiz.aspx?id= | Same quiz edited in two Admin tabs | tab A saves, then stale tab B saves | Second save refused (optimistic concurrency) | tab A -> 302; tab B -> 200 msg='This quiz changed or was deleted. Reopen it before editing.'; title now=QA_TEST_ Quiz v3 | **PASS** | EXECUTED |
| AQ10 | /Students/Quiz.aspx | Deleted quiz hidden from students | after quiz three deleted | Not listed; direct URL says not found | listed=False; direct=Quiz not found. | **PASS** | EXECUTED |
| ADL1 | /Admin/ManageResources.aspx | Delete lesson with no dependents | QA_TEST_ Lesson One (edited) | Deleted (sections cascade), confirm prompt | msg='Lesson deleted.'; lessons 11->10; sections left=0; confirm=True | **PASS** | EXECUTED |
| ADL2 | /Admin/ManageResources.aspx | Delete the same lesson twice (stale page) | replay | Friendly, nothing else deleted | HTTP 200; msg='Lesson deleted.'; lessons=10 | **PASS** | EXECUTED |
| ADL3 | /Admin/ManageResources.aspx | Delete lesson that has a quiz + submissions | QA_TEST_ Lesson Two | Blocked with friendly message (or intentional cascade) | msg='This lesson has related activity and cannot be deleted yet.'; lessons 10->10; YSOD=False | **PASS** | EXECUTED |
| ADL4 | /Admin/ManageResources.aspx | Delete a lesson whose quiz was deleted (no submissions, no posts, no enrolments) | QA_TEST_ Lesson Three | Lesson can be deleted | quiz delete -> /Admin/ManageResources.aspx?quizDeleted=1; assessment row kept (IsDeleted=1): 1; lesson delete msg='This lesson has related activity and cannot be deleted yet.'; lessons 11->11 | **FAIL** | EXECUTED |
| MU01 | /Admin/ManageUsers.aspx | User list loads; names encoded | Admin | All users, O'Brien encoded | users in grid=12 / DB 12; O'Brien encoded=True | **PASS** | EXECUTED |
| MU02 | /Admin/ManageUsers.aspx | Change role Student->Admin->Student; existing session follows | QA_TEST_ Student Two (1015) | Role saved; next request uses new role | as Admin: Student2 session GET /Admin/Dashboard -> 200 ; after demote -> 302 /Students/Dashboard.aspx; DB role=Student | **PASS** | EXECUTED |
| MU03 | /Admin/ManageUsers.aspx | Admin demotes own account | self (001) | Blocked | msg='You cannot change your own role here.'; role=Admin | **PASS** | EXECUTED |
| MU04 | /Admin/ManageUsers.aspx | Admin deletes own account | self (001) | Blocked | msg='You cannot delete your own account.'; exists=1 | **PASS** | EXECUTED |
| MU05 | /Admin/ManageUsers.aspx | Demote the last Admin | n/a | Blocked | Not executed: would require demoting real Admin accounts (001, 1005). Code at ManageUsers.aspx.cs:61 blocks demoting when COUNT(Admin)<=1, but the check is not atomic (race). | **N/A** | STATIC |
| MU06 | /Admin/ManageUsers.aspx | Delete user who has plans/submissions/posts | QA_TEST_ Student Two (1015) | Blocked with friendly message | msg='This user has activity and cannot be deleted here.'; exists=1 | **PASS** | EXECUTED |
| MU07 | /Admin/ManageUsers.aspx | Delete user without activity | QA_TEST_' OR 1=1 -- (1016) | Confirmation prompt, then deleted; verification codes cascade | confirm prompt in row=False; msg='User deleted.'; exists=0; codes 2->0 | **FAIL** | EXECUTED |
| MU08 | /Admin/ManageUsers.aspx | Delete the same user twice (stale page) | replay of delete postback | Friendly, no other row affected | HTTP 200; no other row affected (users 11), but message says 'User deleted.' again — misleading (rows affected not checked) | **PASS** | EXECUTED |
| MU09 | /Admin/ManageUsers.aspx | User deleted while logged in | QA_TEST_ O'Brien… (1017) | Next request is logged out, no crash | login -> /Students/Dashboard.aspx; before delete 200; delete msg='User deleted.'; after delete -> 302 /Account/Login.aspx | **PASS** | EXECUTED |
| MD01 | /Admin/ManageDiscussions.aspx | Moderation list shows student posts encoded | Admin | QA posts listed, HTML-encoded | QA post encoded=True | **PASS** | EXECUTED |
| MD02 | /Admin/ManageDiscussions.aspx | Search with apostrophe | O'Brien | Finds QA posts, no error | HTTP 200; count='2 discussion(s)' | **PASS** | EXECUTED |
| MD03 | /Admin/DiscussionDetail.aspx?id=2 | Delete a reply | first reply on QA post 2 (ctl00$MainContent$gvReplies$ctl02$ctl00) | Reply deleted, confirm prompt | msg='Reply deleted.'; replies 1->0; confirm=True | **PASS** | EXECUTED |
| MD04 | /Admin/ManageDiscussions.aspx | Delete thread (duplicate QA post) from list | PostID=3 | Thread + replies deleted | msg='Thread and its replies deleted.'; exists=0 | **PASS** | EXECUTED |
| MD05 | /Admin/DiscussionDetail.aspx | Delete a thread that was already deleted in another tab | stale detail page for PostID=3 | 'already deleted' message | HTTP 302 -> /Admin/ManageDiscussions.aspx?deleted=1 (list then shows 'Thread and its replies deleted.') | **FAIL** | EXECUTED |
| MD06 | /Admin/DiscussionDetail.aspx?id=2 | Delete the same reply twice (stale page) | replay | 'already deleted' | HTTP 200; msg='Reply was already deleted.' | **PASS** | EXECUTED |
| NAV-Admin | all reachable links | Crawl internal links as Admin | start /Admin/Dashboard.aspx, 107 URLs requested | No 404/500/YSOD | 107 URLs OK | **PASS** | EXECUTED |
| NAV-Guest | all reachable links | Crawl internal links as Guest | start /Public/Default.aspx, 34 URLs requested | No 404/500/YSOD | 34 URLs OK | **PASS** | EXECUTED |
| NAV-Student | all reachable links | Crawl internal links as Student | start /Students/Dashboard.aspx, 119 URLs requested | No 404/500/YSOD | 119 URLs OK | **PASS** | EXECUTED |
| ERR-nothereaspx | /nothere.aspx | Request a non-existent URL | /nothere.aspx | Friendly custom 404 page | HTTP 404 ; default ASP.NET/IIS error page=True; stack/version info=True | **FAIL** | EXECUTED |
| ERR-notherehtml | /nothere.html | Request a non-existent URL | /nothere.html | Friendly custom 404 page | HTTP 404 ; default ASP.NET/IIS error page=True; stack/version info=False | **FAIL** | EXECUTED |
| ERR-Studentsnothereaspx | /Students/nothere.aspx | Request a non-existent URL | /Students/nothere.aspx | Friendly custom 404 page | HTTP 404 ; default ASP.NET/IIS error page=True; stack/version info=True | **FAIL** | EXECUTED |
| ERR-YSOD | Students/Discussion.aspx etc. | Deliberate server error shown to user | <b> in a form field (localhost) | Custom error page, no stack trace | Yellow screen with full stack trace for localhost (customErrors=RemoteOnly, no defaultRedirect, debug=true). Remote users get the generic ASP.NET error page (not verifiable from localhost). | **FAIL** | EXECUTED |
| FILE-AppCodeAuthHelpercs | /App_Code/AuthHelper.cs | Direct HTTP request for a non-public file (Guest) | /App_Code/AuthHelper.cs | Blocked (403/404) | IIS status 404.8 (request filtering), connection closed by IIS Express; curl code 000 | **PASS** | EXECUTED |
| FILE-AppCodeDBHelpercs | /App_Code/DBHelper.cs | Direct HTTP request for a non-public file (Guest) | /App_Code/DBHelper.cs | Blocked (403/404) | IIS status 404.8 (request filtering), connection closed by IIS Express; curl code 000 | **PASS** | EXECUTED |
| FILE-AppDataLessonMediagiti | /App_Data/LessonMedia/.gitignore | Direct HTTP request for a non-public file (Guest) | /App_Data/LessonMedia/.gitignore | Blocked (403/404) | IIS status 404.8 (request filtering), connection closed by IIS Express; curl code 000 | **PASS** | EXECUTED |
| FILE-AppDataMealBuilderOrig | /App_Data/MealBuilderOriginals/plate-full.png | Direct HTTP request for a non-public file (Guest) | /App_Data/MealBuilderOriginals/plate-full.png | Blocked (403/404) | IIS status 404.8 (request filtering), connection closed by IIS Express; curl code 000 | **PASS** | EXECUTED |
| FILE-bin | /bin/ | Direct HTTP request for a non-public file (Guest) | /bin/ | Blocked (403/404) | IIS status 404.8 (request filtering), connection closed by IIS Express; curl code 000 | **PASS** | EXECUTED |
| FILE-Claude20outputspreview | /Claude%20outputs/*.png | Direct HTTP request for a non-public file (Guest) | /Claude%20outputs/preview-admin-dashboard.png | Not served | HTTP 200 — 9 development screenshots (incl. Admin dashboard) are publicly downloadable | **FAIL** | EXECUTED |
| FILE-ContentImagesMealBuild | /Content/Images/MealBuilder/ATTRIBUTION.md | Direct HTTP request for a non-public file (Guest) | /Content/Images/MealBuilder/ATTRIBUTION.md | Blocked (403/404) | HTTP 404 (low); bytes=7011 | **PASS** | EXECUTED |
| FILE-DatabaseCreateDatabase | /Database/CreateDatabase.sql | Direct HTTP request for a non-public file (Guest) | /Database/CreateDatabase.sql | Blocked (403/404) | HTTP 404 (sensitive); bytes=6983 | **PASS** | EXECUTED |
| FILE-DatabaseRepairOriginal | /Database/RepairOriginalAdmin.sql | Direct HTTP request for a non-public file (Guest) | /Database/RepairOriginalAdmin.sql | Blocked (403/404) | HTTP 404 (sensitive); bytes=6993 | **PASS** | EXECUTED |
| FILE-DatabaseSeedTestAccoun | /Database/SeedTestAccounts.sql | Direct HTTP request for a non-public file (Guest) | /Database/SeedTestAccounts.sql | Blocked (403/404) | HTTP 404 (sensitive); bytes=6987 | **PASS** | EXECUTED |
| FILE-DocsPhase7Reviewmd | /Docs/Phase7-Review.md | Direct HTTP request for a non-public file (Guest) | /Docs/Phase7-Review.md | Blocked (403/404) | HTTP 404 (low); bytes=6971 | **PASS** | EXECUTED |
| FILE-elmahaxd | /elmah.axd | Direct HTTP request for a non-public file (Guest) | /elmah.axd | Blocked (403/404) | HTTP 404 (low); bytes=4806 | **PASS** | EXECUTED |
| FILE-gitconfig | /.git/config | Direct HTTP request for a non-public file (Guest) | /.git/config | Blocked (403/404) | HTTP 404 (sensitive); bytes=4576 | **PASS** | EXECUTED |
| FILE-gitHEAD | /.git/HEAD | Direct HTTP request for a non-public file (Guest) | /.git/HEAD | Blocked (403/404) | HTTP 404 (sensitive); bytes=4572 | **PASS** | EXECUTED |
| FILE-gitignore | /.gitignore | Direct HTTP request for a non-public file (Guest) | /.gitignore | Blocked (403/404) | HTTP 404 (sensitive); bytes=6949 | **PASS** | EXECUTED |
| FILE-Globalasax | /Global.asax | Direct HTTP request for a non-public file (Guest) | /Global.asax | Blocked (403/404) | IIS status 404.7 (request filtering), connection closed by IIS Express; curl code 000 | **PASS** | EXECUTED |
| FILE-Globalasaxcs | /Global.asax.cs | Direct HTTP request for a non-public file (Guest) | /Global.asax.cs | Blocked (403/404) | IIS status 404.7 (request filtering), connection closed by IIS Express; curl code 000 | **PASS** | EXECUTED |
| FILE-LearningHubslnx | /LearningHub.slnx | Direct HTTP request for a non-public file (Guest) | /LearningHub.slnx | Blocked (403/404) | HTTP 404 (low); bytes=6961 | **PASS** | EXECUTED |
| FILE-PROJECTROADMAPtxt | /PROJECT_ROADMAP.txt | Direct HTTP request for a non-public file (Guest) | /PROJECT_ROADMAP.txt | Not served | HTTP 200 — internal planning document (11 KB) is publicly downloadable; no credentials found in it | **FAIL** | EXECUTED |
| FILE-qatestsQaHttpps1 | /qa-tests/QaHttp.ps1 | Direct HTTP request for a non-public file (Guest) | /qa-tests/QaHttp.ps1 | Blocked (403/404) | HTTP 404 (sensitive); bytes=6967 | **PASS** | EXECUTED |
| FILE-READMEmd | /README.md | Direct HTTP request for a non-public file (Guest) | /README.md | Blocked (403/404) | HTTP 404 (low); bytes=6947 | **PASS** | EXECUTED |
| FILE-SiteMaster | /Site.Master | Direct HTTP request for a non-public file (Guest) | /Site.Master | Blocked (403/404) | IIS status 404.7 (request filtering), connection closed by IIS Express; curl code 000 | **PASS** | EXECUTED |
| FILE-SiteMastercs | /Site.Master.cs | Direct HTTP request for a non-public file (Guest) | /Site.Master.cs | Blocked (403/404) | IIS status 404.7 (request filtering), connection closed by IIS Express; curl code 000 | **PASS** | EXECUTED |
| FILE-StudentsDashboardaspxc | /Students/Dashboard.aspx.cs | Direct HTTP request for a non-public file (Guest) | /Students/Dashboard.aspx.cs | Blocked (403/404) | IIS status 404.7 (request filtering), connection closed by IIS Express; curl code 000 | **PASS** | EXECUTED |
| FILE-TestsTestAuthenticatio | /Tests/Test-Authentication.ps1 | Direct HTTP request for a non-public file (Guest) | /Tests/Test-Authentication.ps1 | Blocked (403/404) | HTTP 404 (sensitive); bytes=6987 | **PASS** | EXECUTED |
| FILE-traceaxd | /trace.axd | Direct HTTP request for a non-public file (Guest) | /trace.axd | Blocked (403/404) | HTTP 500 (sensitive); bytes=3052 | **PASS** | EXECUTED |
| FILE-vs | /.vs/ | Direct HTTP request for a non-public file (Guest) | /.vs/ | Blocked (403/404) | HTTP 403 (low); bytes=5291 | **PASS** | EXECUTED |
| FILE-Webconfig | /Web.config | Direct HTTP request for a non-public file (Guest) | /Web.config | Blocked (403/404) | IIS status 404.8 (request filtering), connection closed by IIS Express; curl code 000 | **PASS** | EXECUTED |
| HDR01 | /Public/Default.aspx | Security headers (clickjacking, MIME sniffing, CSP) | GET | X-Frame-Options/CSP frame-ancestors, X-Content-Type-Options | X-Frame-Options=False; CSP=False; X-Content-Type-Options=False | **FAIL** | EXECUTED |
| HDR02 | /Public/Default.aspx | Version-disclosure headers | GET | No framework version headers | X-SourceFiles: =?UTF-8?B?QzpcU3VoYXliIFBDXEJhY2hlbG9yJ3MgWWVhciAyXFNlbWVzdGVyIDJcV2ViIEFwcGxpY2F0aW9uc1xMZWFybmluZ0h1YlxQdWJsaWNcRGVmYXVsdC5hc3B4?= ; Server: Microsoft-IIS/10.0 ; X-AspNet-Version: 4.0.30319 ; X-Powered-By: ASP.NET | **FAIL** | EXECUTED |
| VS01 | /Admin/ManageUsers.aspx | Tampered __VIEWSTATE (holds EditUserId) | 1 char flipped | Rejected by MAC validation; friendly error | HTTP 500; title='Validation of viewstate MAC failed. If this application is hosted by a Web Farm ' | **FAIL** | EXECUTED |
| VS02 | /Admin/ManageUsers.aspx | Another Admin replays this Admin's form (CSRF-style, ViewStateUserKey) | form from session A posted with session B | Rejected | HTTP 500; MAC/ViewState error=True | **PASS** | EXECUTED |
| VS03 | Students/Quiz.aspx, MealBuilder | Server-controlled values in hidden fields | review of rendered forms | Role/UserID/score/servings not client-controlled | Role/UserID come from Session (server); quiz score computed server-side; QuizVersion & EditUserId in MAC-protected ViewState; Meal plate servings in Session. No hidden inputs carry these values. | **PASS** | EXECUTED |
| CC01 | /Admin/AddIngredient.aspx | Same ingredient edited in two tabs | tab A calories=111, then stale tab B calories=222 + serving 1 cup | Second save warned (optimistic concurrency like the quiz editor) | A -> 302, B -> 302; DB now: 222.00 kcal, 1 cup — silent last-write-wins, tab A's change lost without warning | **FAIL** | EXECUTED |
| CC02 | /Students/MealBuilder.aspx | Two different students save at the same moment | n/a | Both saved, no mix-up | Not executed against the real student account to avoid adding plans to it; each save is a separate transaction keyed by Session UserID, plates are per-session (STATIC). | **N/A** | STATIC |
| UI01 | /Students/LessonViewer.aspx | Very long unbroken string at 500 px width (headless Edge) | 20,000-char word (QA_TEST_ Lesson Two) | Wraps inside the card | Text runs past the card edge and is clipped (.app-page overflow:clip; no overflow-wrap on lesson/post paragraphs) | **FAIL** | EXECUTED |
| UI02 | /Admin/ManageUsers.aspx | Wide grid at 500 px width | 8-column grid | Readable / scrollable | Table wider than card; it is display:block + overflow-x:auto (Site.css:45) so it scrolls horizontally — acceptable | **PASS** | EXECUTED |
| UI03 | Public + Student + Admin pages | Desktop 1366 px layout | 9 pages screenshotted | No overlap/overflow | Home, Browse, Register, Student Dashboard, Meal Builder, Lesson Viewer, Post Detail, Manage Food, Manage Users render without overlap at 1366 px | **PASS** | EXECUTED |
| UI04 | all | True phone width (390 px) | headless Edge | n/a | NOT TESTED: headless Edge enforces a 496 px minimum layout width (verified with a calibration page); 390 px screenshots were discarded as invalid | **N/A** | STATIC |
| UI05 | all .aspx | Page titles, img alt, input labels | markup review + crawl | Every page titled; images have alt; inputs labelled | All 30 routable pages set Title (ManageQuizzes is a redirect); every <img> has alt; all TextBox/DropDownList have AssociatedControlID labels. Site.Master <title> is just "LearningHub" fallback. | **PASS** | STATIC |
| UI06 | all | Colour contrast | n/a | WCAG AA | NOT TESTED: no contrast tooling available; screenshots taken without animation scripts so faded entry states are not representative | **N/A** | STATIC |
| EMPTY01 | Public/Default, Browse, MealBuilder, Admin Da… | Completely empty tables (fresh install) | n/a | Friendly empty states, no errors | Not executed (would require deleting data). Code has empty states: Default pnlFeaturedMessage, Browse pnlEmpty, MealBuilder pnlNoFoods + per-section "No ingredients", GridView EmptyDataText everywhere; Dashboard AVG NULL handled; … | **PASS** | STATIC |
| EMPTY02 | /Students/Dashboard.aspx | New user with zero activity | QA Student2 before tests | Zeros, "No quizzes yet", empty tables | Lessons 0, Quizzes 0, Average "No quizzes yet", Plans 0 (IDOR5) | **PASS** | EXECUTED |

---

## 4. Authorisation matrix (EXECUTED, pre-fix baseline; post-fix re-run identical except the two new error pages)

Sessions: **G** = Guest, **S** = Student 1 (	p078889…, legacy DB role Member), **S2** = Student 2 (qa_test_student2…), **A** = Admin. Each cell shows the actual response; `302 X` = redirect to X. Expected values are in qa-tests/results/auth-matrix.csv; every cell matched.

| Page | Guest (exp: public 200 / else → Login) | Student | Student 2 | Admin | Status |
|---|---|---|---|---|---|
| `/Account/Login.aspx` | 200 | 302 /Students/Dashboard.aspx | 302 /Students/Dashboard.aspx | 302 /Admin/Dashboard.aspx | **PASS** |
| `/Account/MyEnrollments.aspx` | 302 /Account/Login.aspx | 302 /Students/Dashboard.aspx#lessons | 302 /Students/Dashboard.aspx#lessons | 302 /Students/Dashboard.aspx#lessons | **PASS** |
| `/Account/Profile.aspx` | 302 /Account/Login.aspx | 200 | 200 | 200 | **PASS** |
| `/Account/Register.aspx` | 200 | 302 /Students/Dashboard.aspx | 302 /Students/Dashboard.aspx | 302 /Admin/Dashboard.aspx | **PASS** |
| `/Account/VerifyEmail.aspx` | 200 | 302 /Students/Dashboard.aspx | 302 /Students/Dashboard.aspx | 302 /Admin/Dashboard.aspx | **PASS** |
| `/Admin/AddIngredient.aspx` | 302 /Account/Login.aspx | 302 /Students/Dashboard.aspx | 302 /Students/Dashboard.aspx | 200 | **PASS** |
| `/Admin/AddLesson.aspx` | 302 /Account/Login.aspx | 302 /Students/Dashboard.aspx | 302 /Students/Dashboard.aspx | 200 | **PASS** |
| `/Admin/AddQuiz.aspx` | 302 /Account/Login.aspx | 302 /Students/Dashboard.aspx | 302 /Students/Dashboard.aspx | 200 | **PASS** |
| `/Admin/Dashboard.aspx` | 302 /Account/Login.aspx | 302 /Students/Dashboard.aspx | 302 /Students/Dashboard.aspx | 200 | **PASS** |
| `/Admin/DiscussionDetail.aspx` | 302 /Account/Login.aspx | 302 /Students/Dashboard.aspx | 302 /Students/Dashboard.aspx | 200 | **PASS** |
| `/Admin/ManageDiscussions.aspx` | 302 /Account/Login.aspx | 302 /Students/Dashboard.aspx | 302 /Students/Dashboard.aspx | 200 | **PASS** |
| `/Admin/ManageFood.aspx` | 302 /Account/Login.aspx | 302 /Students/Dashboard.aspx | 302 /Students/Dashboard.aspx | 200 | **PASS** |
| `/Admin/ManageQuizzes.aspx` | 302 /Account/Login.aspx | 302 /Students/Dashboard.aspx | 302 /Students/Dashboard.aspx | 302 /Admin/ManageResources.aspx | **PASS** |
| `/Admin/ManageResources.aspx` | 302 /Account/Login.aspx | 302 /Students/Dashboard.aspx | 302 /Students/Dashboard.aspx | 200 | **PASS** |
| `/Admin/ManageUsers.aspx` | 302 /Account/Login.aspx | 302 /Students/Dashboard.aspx | 302 /Students/Dashboard.aspx | 200 | **PASS** |
| `/Public/About.aspx` | 200 | 200 | 200 | 200 | **PASS** |
| `/Public/Browse.aspx` | 200 | 200 | 200 | 200 | **PASS** |
| `/Public/Default.aspx` | 200 | 200 | 200 | 200 | **PASS** |
| `/Public/ResourceDetail.aspx` | 200 | 200 | 200 | 200 | **PASS** |
| `/Students/Assessment.aspx` | 302 /Account/Login.aspx | 302 /Students/Quiz.aspx | 302 /Students/Quiz.aspx | 302 /Admin/Dashboard.aspx | **PASS** |
| `/Students/AssessmentResult.aspx` | 302 /Account/Login.aspx | 302 /Students/QuizResult.aspx | 302 /Students/QuizResult.aspx | 302 /Admin/Dashboard.aspx | **PASS** |
| `/Students/Dashboard.aspx` | 302 /Account/Login.aspx | 200 | 200 | 302 /Admin/Dashboard.aspx | **PASS** |
| `/Students/Discussion.aspx` | 302 /Account/Login.aspx | 200 | 200 | 302 /Admin/Dashboard.aspx | **PASS** |
| `/Students/LessonViewer.aspx` | 302 /Account/Login.aspx | 200 | 200 | 302 /Admin/Dashboard.aspx | **PASS** |
| `/Students/MealBuilder.aspx` | 302 /Account/Login.aspx | 200 | 200 | 302 /Admin/Dashboard.aspx | **PASS** |
| `/Students/MealPlanDetail.aspx` | 302 /Account/Login.aspx | 200 | 200 | 302 /Admin/Dashboard.aspx | **PASS** |
| `/Students/MyMealPlans.aspx` | 302 /Account/Login.aspx | 200 | 200 | 302 /Admin/Dashboard.aspx | **PASS** |
| `/Students/PostDetail.aspx` | 302 /Account/Login.aspx | 200 | 200 | 302 /Admin/Dashboard.aspx | **PASS** |
| `/Students/Quiz.aspx` | 302 /Account/Login.aspx | 200 | 200 | 302 /Admin/Dashboard.aspx | **PASS** |
| `/Students/QuizResult.aspx` | 302 /Account/Login.aspx | 200 | 200 | 302 /Admin/Dashboard.aspx | **PASS** |
| `/LessonMedia.ashx?id=1` | 401 | 404 | 404 | 404 | **PASS** |
| `/Account/Logout.aspx (as G)` | 302 /Account/Login.aspx; then Profile -> 302 /Account/Login.aspx |  |  |  | **PASS** |
| `/Account/Logout.aspx (as S)` | 302 /Account/Login.aspx; then Profile -> 302 /Account/Login.aspx |  |  |  | **PASS** |
| `/Account/Logout.aspx (as A)` | 302 /Account/Login.aspx; then Profile -> 302 /Account/Login.aspx |  |  |  | **PASS** |

**URL-variation and postback attacks (all PASS):** `/admin/dashboard.aspx`, `/ADMIN/DASHBOARD.ASPX`, trailing `/`, `/Admin/Dashboard.aspx/extra` (path info), `//`, `/./`, `/Public/../Admin/`, `/%41dmin/`, `%20` and `.` suffixes, `;.css` → Guest redirected to Login, Student to Students/Dashboard (or 404). Admin *Delete user* and *Add ingredient* postbacks replayed from a Student session and from no session → rejected, no data changed (AZ-PB1–3). Rule check: **no Admin page was reachable by a Student or Guest.**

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

---

## 10. Fix log (approved fixes, before/after)

Each fix was applied on its own, then the site was rebuilt (`aspnet_compiler`, exit 0, no warnings) and re-tested against the isolated QA server. The re-test scripts are in `qa-tests/Test-50-FixVerification.ps1` (run `-Bugs BUG-xx`), and the raw results are in `qa-tests/results/fix-verification.csv`.

### 10.1 What changed, in plain language

| # | Bug | Files | What the change does |
|---|---|---|---|
| 1 | BUG-01 | `Web.config`, `Global.asax.cs`, **new** `Public/Error.aspx(.cs)`, `Public/NotFound.aspx(.cs)` | `customErrors mode="On"` sends any crash to a friendly *Something went wrong* page, and missing pages to *Page not found* (`httpErrors` also covers non-.aspx files). `Application_Error` recognises ASP.NET's "dangerous characters" block and shows a message explaining that `<` and `>` aren't allowed. `debug="false"` for submission. The security check itself is unchanged. |
| 2 | BUG-02 | `Students/MealBuilder.aspx:146` | `<%#` → `<%#:`, so the food name is HTML-encoded in the `aria-label` attribute. |
| 3 | BUG-05 | `Students/Discussion.aspx.cs` | After saving a post the page **redirects** (`?LessonID=…&posted=1`), so refreshing reloads the list instead of re-posting (Post-Redirect-Get). |
| 4 | BUG-07 | `Account/Login.aspx.cs` | For unknown emails the password is still checked against a one-time "dummy" hash, so every failed login takes the same time. |
| 5 | BUG-08 | `Students/LessonViewer.aspx.cs` | Progress is inserted only if the lesson still exists (`INSERT … SELECT … FROM LearningResources`). A try/catch and a rows-saved check show "This lesson is no longer available." |
| 6 | BUG-09 | `Public/Browse.aspx.cs` | Search uses `CHARINDEX` (contains-text) instead of `LIKE`, so `%`, `_` and `[ ]` are matched literally. |
| 7 | BUG-11 | `Account/Profile.aspx.cs`, `Students/Dashboard.aspx(.cs)` | Profile uses the same `AuthHelper.IsValidFullName` rule as Register. The Dashboard's duplicate profile editor was removed, and its welcome card now opens `Account/Profile.aspx`. |
| 8 | BUG-03 | `Account/Profile.aspx(.cs)` | The email is shown read-only and is never updated. A new **Change password** form requires the current password (with the same 5-tries throttle as login), applies the Register strength rule in the browser and on the server, requires matching confirmation and a different password, and saves a salted PBKDF2 hash. |
| 9 | BUG-12 | `Admin/ManageUsers.aspx` | Delete is now a `TemplateField` LinkButton with `confirm('Delete this user? …')`. |
| 10 | BUG-13 | `Admin/ManageFood.aspx.cs`, `ManageUsers.aspx.cs`, `ManageDiscussions.aspx.cs`, `DiscussionDetail.aspx.cs` (lessons in fix 14) | The number of rows actually deleted is checked. If it's 0, the message says "already deleted" instead of "deleted". |
| 11 | BUG-14 | `Admin/AddLesson.aspx.cs` | The garbled `â€“` text was replaced with `-`. Zero sections now says "Add at least one section." (`RemoveEmptyEntries`). |
| 12 | BUG-15 | `Content/Theme3D.css`, `Site.Master` (`?v=3`) | `overflow-wrap: break-word` on page paragraphs, so very long words wrap inside the card. |
| 13 | BUG-17 | `Web.config` | Sends `X-Frame-Options: SAMEORIGIN` and `X-Content-Type-Options: nosniff`; removes `X-Powered-By` and `X-AspNet-Version`. |
| 14 | BUG-04 | `Admin/ManageResources.aspx(.cs)` | Lesson delete runs one transaction: the quiz's student results, then its questions, then the quiz(zes) including soft-deleted ones, then the lesson. `SET XACT_ABORT ON` rolls back everything if the lesson still has discussion posts or student progress (still blocked by design, with a clear message). The confirm text warns about quiz results. |
| 15 | BUG-06 | **new** `Database/AddMealPlanItemNutrition.sql` (**run on WAPP_G4**), `CreateDatabase.sql`, `README.md`, `Students/MealBuilder.aspx.cs`, `MealPlanDetail.aspx(.cs)`, `MyMealPlans.aspx(.cs)` | `MealPlanItems` now stores Calories/Protein/Carbs/Fat copied from `FoodItems` at save time, and plan pages total those stored values. Existing plans were back-filled with their current values, so no total changed (your plan 3002 is still 732 kcal). **Teammates must run the migration on their own databases.** |
| 16 | BUG-21 | `Students/MealPlanDetail.aspx(.cs)`, `MyMealPlans.aspx(.cs)` | A **Delete this plan** button (with confirm) deletes the items and then the plan in one transaction, `WHERE … AND UserID = @UserId`, so students can only delete their own plans. It then redirects to My Meal Plans with "Meal plan deleted." |

**Open notes for the team:**
- (a) **BUG-04:** lessons that have discussion posts or student progress are still protected from deletion. Deleting those too would be two more `DELETE` lines, if you want it.
- (b) **BUG-05:** a browser refresh no longer re-posts. Re-submitting an *old* form via Back then Resubmit can still post twice; fixing that needs a one-time token (same approach as open BUG-10).
- (c) **Debug mode:** `debug="false"` disables the local demo verification code (`999999`), which only applied when no SMTP credentials are set. Visual Studio may offer to re-enable debug on F5. Accept while developing, then set it back to false before submission.

### 10.2 Before/after results (all EXECUTED)

| Bug | Test | Before | After (re-tested) | Status |
|---|---|---|---|---|
| BUG-01 | R11 | HTTP 500 YSOD with stack trace | HTTP 302 -> /Public/Error.aspx?reason=html; error page HTTP 400 'Something went wrong', explains < >=True, stack trace=False; account created=0 | **PASS** |
| BUG-01 | BR06 | HTTP 500 YSOD | HTTP 302 -> /Public/Error.aspx?reason=html | **PASS** |
| BUG-01 | DS05 | HTTP 500 YSOD | HTTP 302 -> /Public/Error.aspx?reason=html; still logged in afterwards=True | **PASS** |
| BUG-01 | ID01s | HTTP 500 YSOD | HTTP 302 -> /Public/Error.aspx?reason=html | **PASS** |
| BUG-01 | MB02 | HTTP 500 YSOD (event validation) | HTTP 302 -> /Public/Error.aspx?aspxerrorpath=/Students/MealBuilder.aspx; page 'Something went wrong'; stack trace=False | **PASS** |
| BUG-01 | VS01 | HTTP 500 YSOD (ViewState MAC) | HTTP 302 -> /Public/Error.aspx?aspxerrorpath=/Admin/ManageUsers.aspx | **PASS** |
| BUG-01 | ERR /nothere.aspx | Default ASP.NET/IIS 404 screen (version info) | final HTTP 404 'Page not found' via [302->/Public/NotFound.aspx?aspxerrorpath=/nothere.aspx]; ASP.NET/IIS text=False | **PASS** |
| BUG-01 | ERR /nothere.html | Default ASP.NET/IIS 404 screen (version info) | final HTTP 404 'Page not found' via []; ASP.NET/IIS text=False | **PASS** |
| BUG-01 | ERR /Students/nothere.aspx | Default ASP.NET/IIS 404 screen (version info) | final HTTP 404 'Page not found' via [302->/Public/NotFound.aspx?aspxerrorpath=/Students/nothere.aspx]; ASP.NET/IIS text=False | **PASS** |
| BUG-01 | REGR | Home 200 | Home page HTTP 200 after config change | **PASS** |
| BUG-02 | XSS01 | aria-label='Servings of QA_TEST_ Hershey's x' onmouseover='alert(document.domain)' data-x=''> | aria-label='Servings of QA_TEST_ Hershey&#39;s x&#39; onmouseover=&#39;alert(document.domain)&#39; data-x=&#39;'> | **PASS** |
| BUG-05 | DS07 | First POST HTTP 200 (no redirect); refresh re-sent POST; posts 1->2 | POST 302 -> /Students/Discussion.aspx?LessonID=1&posted=1; landing shows 'Discussion posted.'=True; 2x refresh (GET): posts 1->2. Note: re-submitting an old form from browser history still posts again (BUG-10-style, no token) | **PASS** |
| BUG-05 | DS02 | validation message | too-short post: HTTP 200 msg='Choose a lesson and write 10–2000 characters.' | **PASS** |
| BUG-07 | L04.t | existing email 1648 ms vs unknown email 7 ms | existing email median 2153 ms [2160,2153,2043,2071] vs unknown email median 2133 ms [2116,2133,2205,2077] | **PASS** |
| BUG-07 | L01/L02/L03 | logins work | QA student -> /Students/Dashboard.aspx; Student -> /Students/Dashboard.aspx; Admin -> /Admin/Dashboard.aspx | **PASS** |
| BUG-08 | LV04 | HTTP 500 FK violation | HTTP 200; msg contains 'no longer available'=True; YSOD=False | **PASS** |
| BUG-08 | LV02 | mark complete works | lesson 2: HTTP 302 -> /Students/LessonViewer.aspx?LessonID=2; progress='Completed'; enrollments 1->2 | **PASS** |
| BUG-09 | BR02 | search '%': returned all lessons | search '%' -> 0 result(s) (expected 0) | **PASS** |
| BUG-09 | BR03 | search '_': returned all lessons (wildcard) | search '_' -> 2 result(s) (expected 2) | **PASS** |
| BUG-09 | BR12 | search '[a-z]': returned all lessons | search '[a-z]' -> 0 result(s) (expected 0) | **PASS** |
| BUG-09 | BR-case | search 'balanced': n/a | search 'balanced' -> 1 result(s) (expected 1+) | **PASS** |
| BUG-09 | BR-cat | search 'Healthy Eating': n/a | search 'Healthy Eating' -> 6 result(s) (expected 1+) | **PASS** |
| BUG-09 | BR01 | search '': 9 (all) | search '' -> 11 result(s) (expected 11) | **PASS** |
| BUG-11 | PR04 | name '12' accepted | msg='Enter a name containing 2 to 100 characters and at least one letter, and a valid email address.'; DB name='QA_TEST_ Student Two' | **PASS** |
| BUG-11 | PR01 | valid rename works | valid rename saved=True, msg='Profile saved.' (then reverted) | **PASS** |
| BUG-11 | DASH | Dashboard contained a 2nd profile editor (could change email) | Dashboard HTTP 200; profile editor fields present=False; card links to Profile.aspx=True; stats shown=True | **PASS** |
| BUG-03 | PR03 | email changed to qa_test_changed@… and stayed Verified | page has an email input=False; email shown read-only=True; tampered POST with txtEmail -> msg 'Profile saved.'; DB email=qa_test_student2@example.com | **PASS** |
| BUG-03 | PW-neg | no password change feature | wrong current: 'Your current password is incorrect.'; weak: ' \| Use 10-128 characters, with uppercase and lowercase letters, a number and a symbol.'; mismatch: ' \| The new passwords do not match.'; same as old: 'Choose a new password that is different from y… | **PASS** |
| BUG-03 | PW-ok | no password change feature | change -> 'Password changed. Use your new password next time you sign in.'; stored as PBKDF2-SHA256$…; login old pw -> rejected; login new pw -> /Students/Dashboard.aspx | **PASS** |
| BUG-12 | MU07 | no confirm prompt on Delete user | confirm() on QA user's Delete=True; rows with prompt=10; Delete link still reaches handler -> 'This user has activity and cannot be deleted here.'; user still exists=1 | **PASS** |
| BUG-13 | AD03 | 2nd delete said 'Ingredient deleted.' | 1st: 'Ingredient deleted.'; 2nd (stale page): 'This ingredient was already deleted.' | **PASS** |
| BUG-13 | MU08 | 2nd delete said 'User deleted.' | temp user 1018; 1st: 'User deleted.'; 2nd (stale page): 'This user was already deleted.' | **PASS** |
| BUG-13 | MD05 | stale detail Delete redirected with 'Thread and its replies deleted.' | list 1st: 'Thread and its replies deleted.'; list 2nd: 'This thread was already deleted.'; stale detail page: HTTP 200 'This thread was already deleted.' | **PASS** |
| BUG-14 | AL04 | 'Invalid section order.' | msg='Add at least one section. Re-select new uploads before saving again.' | **PASS** |
| BUG-14 | AL05 | 'Use 1(garbled dash)30 sections.' | msg='Use 1-30 sections. Re-select new uploads before saving again.' | **PASS** |
| BUG-14 | AL-sec | '… title (2(garbled dash)150 characters) …' | msg='Each section needs a title (2-150 characters) and text or media. Text is limited to 20,000 characters. Re-select new uploads before saving again.' | **PASS** |
| BUG-14 | AL11 | valid save works | edit QA lesson 2004 -> HTTP 302 -> /Admin/ManageResources.aspx?saved=1 | **PASS** |
| BUG-15 | UI01 | 20,000-char word ran past the card and was clipped at 500 px | Headless Edge 500 px screenshot (lesson-long-after.png): text wraps inside the card; Theme3D.css?v=3 served with the new rule | **PASS** |
| BUG-17 | HDR01 | no X-Frame-Options / X-Content-Type-Options | X-Frame-Options=SAMEORIGIN; X-Content-Type-Options=nosniff | **PASS** |
| BUG-17 | HDR02 | X-AspNet-Version: 4.0.30319; X-Powered-By: ASP.NET | X-AspNet-Version present=False; X-Powered-By present=False; Server header still sent by IIS (cannot be removed in Web.config) | **PASS** |
| BUG-17 | nosniff-assets | n/a | /Content/Theme3D.css?v=3=200 text/css; /Scripts/MealBuilder.js?v=2=200 application/javascript; /Content/Images/MealBuilder/apple.svg=200 image/svg+xml; /Content/Images/hero-bowl.webp=200 image/webp; /Content/Images/MealBuilder/plate-full.png=200 image/png | **PASS** |
| BUG-04 | ADL4 | blocked: 'This lesson has related activity…' (deleted quiz still referenced it) | before [lesson=1 quizzes=1 questions=1 results=0]; msg='Lesson and its quiz deleted.'; after [lesson=0 quizzes=0 questions=0 results=0]; confirm text mentions quiz+results=True | **PASS** |
| BUG-04 | ADL3 | blocked: 'This lesson has related activity…' | before [lesson=1 quizzes=1 questions=1 results=2]; msg='Lesson and its quiz deleted.'; after [lesson=0 quizzes=0 questions=0 results=0] | **PASS** |
| BUG-04 | ADL5 | n/a (new check) | lesson with quiz + discussion post: before [lesson=1 quizzes=1 questions=1 results=0]; msg='This lesson has student progress or discussion posts, so it cannot be deleted.'; after [lesson=1 quizzes=1 questions=1 results=0] (quiz kept = rolled back) | **PASS** |
| BUG-04 | ADL6 | n/a (new check) | after the post was removed: msg='Lesson and its quiz deleted.'; after [lesson=0 quizzes=0 questions=0 results=0] | **PASS** |
| BUG-06 | MIGR | n/a | migration kept existing totals: Student 1's real plan 3002 shows 732 kcal (was 732 before migration) | **PASS** |
| BUG-06 | AU02 | plan kcal 280 -> 480 after Admin edited the food | Admin changed QA_TEST_ Food A 222 -> 333 kcal: plan detail 402 -> 402; My Meal Plans list 402 -> 402 | **PASS** |
| BUG-06 | MB15 | n/a | builder showed 463 kcal; saved plan detail shows 463 kcal; stored per-serving kcal for Food A=333.00; label='Totals when saved'=True | **PASS** |
| BUG-21 | IDOR7 | n/a (no delete feature before) | Student 1 -> delete Student 2's plan 5002: HTTP 200 msg='Meal plan not found or already deleted.'; plan 5002 plan=1 items=2 -> plan=1 items=2; Student 1's own plan 3002 still plan=1 items=4 | **PASS** |
| BUG-21 | MP-DEL | students could not delete plans | plan 5003 plan=1 items=1 -> plan=0 items=0; HTTP 302 -> /Students/MyMealPlans.aspx?deleted=1; list msg='Meal plan deleted.'; still listed=False; dashboard plans 4 -> 3; confirm prompt=True | **PASS** |
| BUG-21 | MP-DEL2 | n/a | delete again from stale page: HTTP 200 msg='Meal plan not found or already deleted.' | **PASS** |
| BUG-21 | MP-GUEST | n/a | guest replay: HTTP 302 -> /Account/Login.aspx; plan 5002 plan=1 items=2 | **PASS** |

**Total (round 1): 52 checks, 52 PASS, 0 FAIL.**

### 10.3 Regression re-run of the original suites (EXECUTED)

Test-22 to 28 and Test-40 were re-run after all fixes. Raw results are in `results/post-fix-regression.csv` (163 rows, 135 PASS / 22 FAIL), `post-fix-auth-matrix.csv` and `post-fix-crawl.csv`. **No regressions were found.** The link crawl found 0 broken links in 262 URLs, and the authorisation matrix, IDOR, quiz scoring and Meal Builder totals are all unchanged. Every remaining FAIL in that file falls into one of four groups:

- **Improvements the old scripts don't recognise:** BR06, BR13, MB14, DS05, VS01, VS02 now redirect to the friendly error page instead of a 500; the matrix flags `/Public/Error.aspx` and `/Public/NotFound.aspx` because they deliberately return 500/404 status codes.
- **Test-data state from the first run:** LV01/02/05 (lesson already completed), L13 and AZ-PB1/2 (QA accounts deleted earlier), IDOR4 (Student 2 now has plans), RD03 (known false positive), L04.t (average skewed by one 4 s warm-up; the median check passes), DS06 (sqlcmd quoting in the old script).
- **Not in the approved list:** QZ09 (BUG-10), CC01 (BUG-16), L14 (BUG-18), FILE-PROJECTROADMAP/Claude outputs (BUG-19).
- **DS07:** the old script re-posts the *old form*, which still duplicates (see note b above). A real F5 refresh no longer does (verified in BUG-05/DS07).

### 10.4 Files changed

`Account/Login.aspx.cs, Account/Profile.aspx(.cs), Admin/AddLesson.aspx.cs, Admin/DiscussionDetail.aspx.cs, Admin/ManageDiscussions.aspx.cs, Admin/ManageFood.aspx.cs, Admin/ManageResources.aspx(.cs), Admin/ManageUsers.aspx(.cs), Content/Theme3D.css, Database/CreateDatabase.sql, Global.asax.cs, Public/Browse.aspx.cs, README.md, Site.Master, Students/Dashboard.aspx(.cs), Students/Discussion.aspx.cs, Students/LessonViewer.aspx.cs, Students/MealBuilder.aspx(.cs), Students/MealPlanDetail.aspx(.cs), Students/MyMealPlans.aspx(.cs), Web.config`. New: `Public/Error.aspx(.cs), Public/NotFound.aspx(.cs), Database/AddMealPlanItemNutrition.sql`. Nothing has been committed; use `git diff` to review every line.

### 10.5 Fix round 2 (2026-11-01): what changed, in plain language

Approved by the project owner: BUG-19, BUG-26, BUG-10, encoding lesson titles in HyperLinkField, Student nav links, BUG-27, BUG-23 and BUG-28. BUG-16 was declined (only one Admin). The same process was used: one fix at a time, rebuild (exit 0, no warnings), re-test, then a regression re-run.

| # | Bug | Files | What the change does |
|---|---|---|---|
| 17 | BUG-19 + BUG-26 | `Web.config`, `Global.asax.cs`, `README.md`, `Docs/Phase7-Review.md`; moved `Claude outputs/*` → `Docs/Screenshots/` and `PROJECT_ROADMAP.txt` → `Docs/`; **deleted** `Scripts/validation.js`, `App_Code/Models/*` (9 unused classes), and the redirect-only stubs `Students/Assessment(.cs)`, `Students/AssessmentResult(.cs)`, `Admin/ManageQuizzes(.cs)`, `Account/MyEnrollments(.cs)` | `hiddenSegments` in Web.config stops IIS serving anything under `Docs`, `Database`, `Tests` or `qa-tests`. The deleted files were unused; old links to the stubs now show the friendly 404. Restore anything with `git checkout HEAD -- <path>`. |
| 18 | BUG-10 | **new** `App_Code/FormToken.cs`, `Students/Quiz.aspx.cs`, `Students/Discussion.aspx.cs`, `Students/PostDetail.aspx.cs` | A one-time token is created when a form is shown and kept in ViewState; saving "spends" it. A double-click or Back → Resubmit finds it already spent and gets "already submitted". A failed validation doesn't spend it, and two tabs get two tokens. |
| 19 | HyperLinkField titles | `Admin/ManageResources.aspx`, `Students/LessonViewer.aspx` | The lesson-title columns are now TemplateFields whose link text uses `<%#:`, so titles are HTML-encoded (HyperLinkField can't encode). |
| 20 | Student nav | `Site.Master`, `Site.Master.cs` | Quizzes, Meal Builder and My Meal Plans links are shown only to Students (including the legacy `Member` role). |
| 21 | BUG-27 | `Students/MealBuilder.aspx.cs`, `Students/MealPlanDetail.aspx.cs` | `Math.Round(…, MidpointRounding.AwayFromZero)`: 6.5% now shows 7%, the same rule as quiz scores. |
| 22 | BUG-23 | **new** `Database/AddDataIntegrityConstraints.sql` (**run on WAPP_G4**), `Database/CreateDatabase.sql`, `README.md`, `Students/LessonViewer.aspx.cs` | The database now refuses bad data itself: no negative nutrition (foods and saved plan items), Score 0–100, Role Student/Admin/Member, no blank or duplicate category names (case-insensitive), no duplicate food per category, one progress row per student per lesson, no food twice in one plan, and lesson blocks must point at real media. The script checks the data first and changes nothing if a rule would fail. Mark-complete treats a duplicate-progress error as "already recorded". **Teammates must run it** (after AddMealPlanItemNutrition.sql). |
| 23 | BUG-28 | **new** `Admin/ManageCategories.aspx(.cs)`; links from `Admin/Dashboard.aspx`, `ManageResources.aspx` and `ManageFood.aspx` | One page with two grids (lesson and food categories): Add, Rename (inline edit) and Delete (with confirm). Duplicate names are refused by the BUG-23 UNIQUE rule, and in-use categories by the foreign key; both show friendly messages. "Already deleted" is detected from rows affected, and usage counts are shown. |

### 10.6 Fix round 2: before/after results (all EXECUTED)

| Bug | Test | Before | After (re-tested) | Status |
|---|---|---|---|---|
| BUG-19 | /PROJECT_ROADMAP.txt | HTTP 200 (downloadable) | HTTP 404 | **PASS** |
| BUG-19 | /Claude%20outputs/preview-admin-dashboar… | HTTP 200 (downloadable) | HTTP 404 | **PASS** |
| BUG-19 | /Docs/PROJECT_ROADMAP.txt | HTTP 200 (downloadable) | HTTP 404 | **PASS** |
| BUG-19 | /Docs/Screenshots/preview-admin-dashboar… | 404 (by file type) / n/a | HTTP 404 | **PASS** |
| BUG-19 | /Docs/Admin-Quiz-Guide.md | 404 (by file type) / n/a | HTTP 404 | **PASS** |
| BUG-19 | /Database/CreateDatabase.sql | 404 (by file type) / n/a | HTTP 404 | **PASS** |
| BUG-19 | /Tests/Test-Authentication.ps1 | 404 (by file type) / n/a | HTTP 404 | **PASS** |
| BUG-19 | /qa-tests/QaHttp.ps1 | 404 (by file type) / n/a | HTTP 404 | **PASS** |
| BUG-26 | /Students/Assessment.aspx | redirect-only stub page | final HTTP 404 'Page not found' | **PASS** |
| BUG-26 | /Students/AssessmentResult.aspx | redirect-only stub page | final HTTP 404 'Page not found' | **PASS** |
| BUG-26 | /Admin/ManageQuizzes.aspx | redirect-only stub page | final HTTP 404 'Page not found' | **PASS** |
| BUG-26 | /Account/MyEnrollments.aspx | redirect-only stub page | final HTTP 404 'Page not found' | **PASS** |
| BUG-26 | build+guard | dead files present | build exit 0 without Models/validation.js; leftover dead files=0; Profile as student=200, as guest -> /Account/Login.aspx; screenshots kept in Docs/Screenshots=9 | **PASS** |
| BUG-10 | QZ09 | double-click: responses 302/302; 2 rows saved | double-click: responses 302/200; submissions 18 -> 19 | **PASS** |
| BUG-10 | QZ10 | Back + Resubmit saved another attempt | 1st HTTP 302 -> /Students/QuizResult.aspx?SubmissionID=3023; same form again: HTTP 200 'These answers were already submitted. Open the quiz again to make another attempt.'; submissions 19 -> 20 | **PASS** |
| BUG-10 | QZ01+ | n/a | submit empty -> 'Answer every question before submitting.'; then answer on the same page -> HTTP 302 -> /Students/QuizResult.aspx?SubmissionID=3024; submissions 20 -> 21 | **PASS** |
| BUG-10 | QZ-tabs | n/a | two tabs = two genuine attempts: HTTP 302 -> /Students/QuizResult.aspx?SubmissionID=3025, HTTP 302 -> /Students/QuizResult.aspx?SubmissionID=3026; submissions 21 -> 23 | **PASS** |
| BUG-10 | DS07b | Back + Resubmit duplicated the post | 1st HTTP 302 -> /Students/Discussion.aspx?LessonID=1&posted=1; same form again: HTTP 200 'This post was already submitted.'; posts 5 -> 6 | **PASS** |
| BUG-10 | DS-dbl | n/a | double-click post: responses 302/200; posts 6 -> 7 | **PASS** |
| BUG-10 | DS-ddl | n/a | change lesson dropdown (postback) then post: HTTP 302 -> /Students/Discussion.aspx?LessonID=2&posted=1; posts 7 -> 8 | **PASS** |
| BUG-10 | RP-resub | Back + Resubmit duplicated the reply | 1st HTTP 302 -> /Students/PostDetail.aspx?PostID=12; again: 'This reply was already submitted.'; replies 0 -> 1 | **PASS** |
| TITLES | ManageResources | raw: >QA_TEST_ <i>italic</i> & co</a> | encoded=True; raw present=False; normal title intact=True | **PASS** |
| TITLES | LessonViewer list | raw: >QA_TEST_ <i>italic</i> & co</a> | encoded=True; raw present=False; link opens lesson=True | **PASS** |
| NAV | Student nav | About, Dashboard, Logout | Student (legacy role Member): [About, Dashboard, Quizzes, Meal Builder, My Meal Plans, Logout] | **PASS** |
| NAV | Guest/Admin nav | unchanged | Guest: [Browse Lessons, About, Login, Register]; Admin: [Browse Lessons, About, Admin, Logout] | **PASS** |
| NAV | links open | n/a | /Students/Quiz.aspx=200; /Students/MealBuilder.aspx=200; /Students/MyMealPlans.aspx=200 | **PASS** |
| BUG-27 | MealBuilder | rice 130 kcal = 6.5% shown as 6% (banker's rounding) | plate = white rice x1: '7% calories, 5% protein, 10% carbs, and 0% fat.' | **PASS** |
| BUG-27 | MealPlanDetail | same plan showed 6% | saved plan 5007 (rice x1): '7% calories, 5% protein, 10% carbs, 0% fat.' | **PASS** |
| BUG-23 | negative calories | accepted by the database (no rule) | rejected by the database, error 547 (test run inside a transaction, rolled back) | **PASS** |
| BUG-23 | score 101 | accepted by the database (no rule) | rejected by the database, error 547 (test run inside a transaction, rolled back) | **PASS** |
| BUG-23 | role Hacker | accepted by the database (no rule) | rejected by the database, error 547 (test run inside a transaction, rolled back) | **PASS** |
| BUG-23 | duplicate lesson category (other case) | accepted by the database (no rule) | rejected by the database, error 2627 (test run inside a transaction, rolled back) | **PASS** |
| BUG-23 | blank food category | accepted by the database (no rule) | rejected by the database, error 547 (test run inside a transaction, rolled back) | **PASS** |
| BUG-23 | duplicate food in category | accepted by the database (no rule) | rejected by the database, error 2627 (test run inside a transaction, rolled back) | **PASS** |
| BUG-23 | duplicate enrolment | accepted by the database (no rule) | rejected by the database, error 2627 (test run inside a transaction, rolled back) | **PASS** |
| BUG-23 | same food twice in a plan | accepted by the database (no rule) | rejected by the database, error 2627 (test run inside a transaction, rolled back) | **PASS** |
| BUG-23 | negative saved nutrition | accepted by the database (no rule) | rejected by the database, error 547 (test run inside a transaction, rolled back) | **PASS** |
| BUG-23 | block -> missing media | accepted by the database (no rule) | rejected by the database, error 547 (test run inside a transaction, rolled back) | **PASS** |
| BUG-23 | section delete | n/a | deleting a section that has an image + image block still works with the new FK (media left=0, blocks left=0); rolled back | **PASS** |
| BUG-23 | migration | n/a | Database/AddDataIntegrityConstraints.sql run on WAPP_G4: exit 0; re-run exit 0 (idempotent); 12 constraints present; existing data had 0 violations | **PASS** |
| BUG-23 | app: food | n/a | edit food with new-category text 'PROTEIN FOODS' (same name, other case) -> HTTP 302 -> /Admin/ManageFood.aspx?saved=1, categories named like it=1; duplicate food -> 'That ingredient already exists in this category.' | **PASS** |
| BUG-23 | app: meal plan | n/a | save plan (chicken added twice = 2 servings in one row): HTTP 302 -> /Students/MealPlanDetail.aspx?MealPlanID=6005 | **PASS** |
| BUG-23 | app: quiz | n/a | quiz submit: HTTP 302 -> /Students/QuizResult.aspx?SubmissionID=4011 | **PASS** |
| BUG-23 | app: mark complete | n/a | lesson 3 first click: 302 -> /Students/LessonViewer.aspx?LessonID=3; same form replayed: 302 -> /Students/LessonViewer.aspx?LessonID=3; progress rows=1 | **PASS** |
| BUG-28 | access | page did not exist | guest -> HTTP 302 -> /Account/Login.aspx; student -> HTTP 302 -> /Students/Dashboard.aspx; dashboard card=True | **PASS** |
| BUG-28 | add | categories could only be created as a side effect | add -> 'Lesson category added.' (rows=1); same name other case -> 'A category called "qa_test_ o'brien's lesson cat" already exists.'; 1 char -> 'Use 2-100 characters for the category name.'; name shown encoded=True | **PASS** |
| BUG-28 | rename | no rename feature | rename -> 'Lesson category renamed.'; rename to existing 'food safety' -> 'A category called "food safety" already exists.'; real 'Food Safety' still 1 row=True; QA name now=1 | **PASS** |
| BUG-28 | delete | no delete feature | grid showed 'Lessons'=1; delete while used -> 'This category still has lessons. Move or delete them first, then delete the category.'; after removing the QA lesson -> 'Category deleted.'; stale 2nd delete -> 'This category was already deleted.'; rows left=0; c… | **PASS** |
| BUG-28 | food categories | no rename/delete feature | add -> 'Food category added.'; delete while a food uses it -> 'This category still has foods. Move or delete them first, then delete the category.'; after deleting that food -> 'Category deleted.'; rows left=0 | **PASS** |
| BUG-28 | list | n/a | real lesson categories listed=4 (4 expected); 'Oils, Nuts &amp; Spreads' encoded once=True | **PASS** |

**Total (round 2): 50 checks, 50 PASS, 0 FAIL. Both rounds together: 102 checks, all PASS.**

### 10.7 Fix round 2: regression re-run (EXECUTED)

Test-22 to 28 and Test-40 were re-run after round 2. Results are in `results/post-fix2-regression.csv` (163 rows, 139 PASS / 18 FAIL), `post-fix2-auth-matrix.csv` and `post-fix2-crawl.csv`. There were **no new failures**, and several round-1 leftovers now pass:
- QZ09 (double-click quiz) and DS07 (old-form re-post), thanks to BUG-10.
- FILE-PROJECTROADMAP and the screenshot test, thanks to BUG-19.

The crawl visited 286 URLs with 0 broken links; the Student crawl grew from 125 to 144 URLs because of the new nav links. `Admin/ManageCategories.aspx` appears in the authorisation matrix as Guest → Login, Student → Students/Dashboard, Admin → 200. The remaining FAILs are the same expected or test-state items explained in §10.3 (CC01 is BUG-16, won't fix).

**Note on the QA server:** between sessions the isolated QA IIS Express process had stopped. One check batch ran against the stopped server and returned "HTTP 0" for every request. The server was restarted and the whole batch re-run; only the re-run results are recorded.

### 10.8 Files changed in round 2

Changed: `Web.config, Global.asax.cs, Site.Master(.cs), README.md, Docs/Phase7-Review.md, Database/CreateDatabase.sql, Students/Quiz.aspx.cs, Students/Discussion.aspx.cs, Students/PostDetail.aspx.cs, Students/LessonViewer.aspx(.cs), Students/MealBuilder.aspx.cs, Students/MealPlanDetail.aspx.cs, Admin/ManageResources.aspx, Admin/ManageFood.aspx, Admin/Dashboard.aspx`. New: `App_Code/FormToken.cs, Admin/ManageCategories.aspx(.cs), Database/AddDataIntegrityConstraints.sql, Docs/Screenshots/*, Docs/PROJECT_ROADMAP.txt`. Deleted: `Scripts/validation.js, App_Code/Models/*.cs (9), Students/Assessment.aspx(.cs), Students/AssessmentResult.aspx(.cs), Admin/ManageQuizzes.aspx(.cs), Account/MyEnrollments.aspx(.cs), Claude outputs/*, PROJECT_ROADMAP.txt` (the last two were moved to /Docs). Nothing has been committed.