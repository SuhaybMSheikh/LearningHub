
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

