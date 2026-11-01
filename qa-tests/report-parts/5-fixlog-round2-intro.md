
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

