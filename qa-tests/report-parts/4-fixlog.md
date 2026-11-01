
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
| BUG-01 | ERR /Students/nothere.asp… | Default ASP.NET/IIS 404 screen (version info) | final HTTP 404 'Page not found' via [302->/Public/NotFound.aspx?aspxerrorpath=/Students/nothere.aspx]; ASP.NET/IIS text=False | **PASS** |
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

**Total: 52 checks, 52 PASS, 0 FAIL.**

### 10.3 Regression re-run of the original suites (EXECUTED)

Test-22 to 28 and Test-40 were re-run after all fixes. Raw results are in `results/post-fix-regression.csv` (163 rows, 135 PASS / 22 FAIL), `post-fix-auth-matrix.csv` and `post-fix-crawl.csv`. **No regressions were found.** The link crawl found 0 broken links in 262 URLs, and the authorisation matrix, IDOR, quiz scoring and Meal Builder totals are all unchanged. Every remaining FAIL in that file falls into one of four groups:

- **Improvements the old scripts don't recognise:** BR06, BR13, MB14, DS05, VS01, VS02 now redirect to the friendly error page instead of a 500; the matrix flags `/Public/Error.aspx` and `/Public/NotFound.aspx` because they deliberately return 500/404 status codes.
- **Test-data state from the first run:** LV01/02/05 (lesson already completed), L13 and AZ-PB1/2 (QA accounts deleted earlier), IDOR4 (Student 2 now has plans), RD03 (known false positive), L04.t (average skewed by one 4 s warm-up; the median check passes), DS06 (sqlcmd quoting in the old script).
- **Not in the approved list:** QZ09 (BUG-10), CC01 (BUG-16), L14 (BUG-18), FILE-PROJECTROADMAP/Claude outputs (BUG-19).
- **DS07:** the old script re-posts the *old form*, which still duplicates (see note b above). A real F5 refresh no longer does (verified in BUG-05/DS07).

### 10.4 Files changed

`Account/Login.aspx.cs, Account/Profile.aspx(.cs), Admin/AddLesson.aspx.cs, Admin/DiscussionDetail.aspx.cs, Admin/ManageDiscussions.aspx.cs, Admin/ManageFood.aspx.cs, Admin/ManageResources.aspx(.cs), Admin/ManageUsers.aspx(.cs), Content/Theme3D.css, Database/CreateDatabase.sql, Global.asax.cs, Public/Browse.aspx.cs, README.md, Site.Master, Students/Dashboard.aspx(.cs), Students/Discussion.aspx.cs, Students/LessonViewer.aspx.cs, Students/MealBuilder.aspx(.cs), Students/MealPlanDetail.aspx(.cs), Students/MyMealPlans.aspx(.cs), Web.config`. New: `Public/Error.aspx(.cs), Public/NotFound.aspx(.cs), Database/AddMealPlanItemNutrition.sql`. Nothing has been committed; use `git diff` to review every line.
