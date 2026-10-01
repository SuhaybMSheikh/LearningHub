# Public nutrition pages

Work branch: feature/public-nutrition-pages, created from master. No commits, merges, or pushes.

## Review on this ARM VM without SQL Server

Stop any previously running copy with Ctrl+C, then run:

~~~powershell
Set-Location 'C:\Users\hassan\source\repos\LearningHub\LearningHub.Public'
dotnet run --launch-profile preview
~~~

Open http://localhost:5082. This explicitly enabled, Development-only visual preview
uses six in-memory public summaries matching the SQL seed. A banner on every page
identifies it. Home, Browse, filters, and About use the real Razor views and stylesheet.
It does not connect to a database, persist anything, switch EF database providers, or
automatically activate when a SQL connection fails. Production ignores the preview flag.

## Run with your friend's existing LocalDB

The supplied screenshot shows server (localdb)\MSSQLLocalDB and database WAPP_G4.
On your friend's computer, open SQL Server Object Explorer, right-click WAPP_G4,
choose New Query, and execute ../Database/AddPublicNutritionLessons.sql there.
This adds dbo.NutritionLessons and the six samples while preserving existing tables.
Then run from LearningHub.Public (requires the .NET 10 SDK):

~~~powershell
dotnet run --launch-profile localdb-wapp
~~~

Open http://localhost:5080. The profile contains the matching LocalDB connection string
with Windows integrated authentication; no username or password is stored. It explicitly
disables preview mode. The LocalDB instance belongs to the currently signed-in Windows
user on that computer. Copying this connection string does not connect your VM to your
friend's laptop. This profile is for their supported LocalDB environment, not this ARM VM.

The screenshot confirms the server/database names only, not the database's table schema.
The additive lesson script matches the new EF model; it does not assume or alter your
friend's existing account/resource tables.

Preview checks passed: featured cards, six browse lessons, search, category, both filters,
conflicting filters, empty results, retained values, and guest messages. SQL execution on
your friend's machine still needs verification. To repeat the preview checks:

~~~powershell
powershell -NoProfile -File .\scripts\Verify-PublicPages.ps1 -BaseUrl http://localhost:5082
~~~

## Why there is a separate project

The repository is https://github.com/SuhaybMSheikh/LearningHub. Its existing application
is an ASP.NET Web Forms skeleton targeting .NET Framework 4.8 in Web.config.
It has no MVC project, .csproj, .sln, EF context, or EF migrations.
The existing ResourceModel describes LearningResources; it does not have the requested
Lesson content fields. The original application and its team folders are unchanged.

The requested fallback, dotnet new mvc, created LearningHub.Public using the installed
.NET 10 framework. ASP.NET Core MVC cannot target the original .NET Framework 4.8.
This is an independent public application, not a conversion or integration of Web Forms.
It uses normal Controllers and Views and the team's LearningHub naming.

The original Account/Login.aspx and Register.aspx use legacy session authentication.
They cannot run inside this ASP.NET Core process. Account/Logout.aspx.cs is still a stub.
The new layout checks User.Identity?.IsAuthenticated and shows disabled Login/Register
or Logout buttons with "Account access coming soon". No account routes or authentication
features were added, and there are no links to unavailable .aspx routes.

## VM and database

Inspected on 1 October 2026:
- Windows ARM64 (win-arm64).
- .NET SDKs 10.0.400 and 10.0.401; ASP.NET Core runtimes 10.0.11 and 10.0.12.
- No SQL Server service, SqlLocalDB executable, or sqlcmd command was detected.
- EF Core SQL Server 10.0.12 is the only added direct package dependency.

SQL Server is not supported natively on Windows ARM64. Compatible options are:
1. Connect from this VM to SQL Server Express/Developer or another edition on a supported
   x64 Windows/Linux machine, configured for TCP connections.
2. Connect to Azure SQL Database.
3. If working on a supported x64 Windows environment later, use its local LocalDB instance.

References:
- https://learn.microsoft.com/en-us/sql/sql-server/sql-server-2025-known-issues
- https://learn.microsoft.com/en-us/sql/sql-server/install/hardware-and-software-requirements-for-installing-sql-server-2025

The SQL Server provider was retained. SQLite/InMemory were not substituted.
A native SQL Server install or an ARM-hosted SQL Server container was not attempted.

## Run inside this Windows VM

1. Obtain a reachable SQL Server or Azure SQL database and login from your team.
   Use the team's intended database (the original Web.config names WAPP_G4).
   If you use a separate development database, have it created first.
2. Connect using a SQL Server query tool on a supported machine, or your existing
   database administration tool. Select that database and execute:
   ../Database/AddPublicNutritionLessons.sql
   This creates only dbo.NutritionLessons and inserts six samples. Rerunning it skips
   existing title/category pairs and does not overwrite their content. It performs no
   drops, resets, deletes, automatic migrations, or changes to the team's existing tables.
   Do not rerun the original CreateDatabase.sql against an existing team database.
3. Open PowerShell inside the Windows VM and run the following. Replace the four uppercase
   connection placeholders with your real server, database, login, and password.
   Keep the real connection string out of source control.

~~~powershell
Set-Location 'C:\Users\hassan\source\repos\LearningHub\LearningHub.Public'
$env:ConnectionStrings__LearningHubDB = 'Server=tcp:YOUR_SERVER,1433;Database=YOUR_DATABASE;User ID=YOUR_LOGIN;Password=YOUR_PASSWORD;Encrypt=True;TrustServerCertificate=False;Connect Timeout=10'
dotnet restore
dotnet build --no-restore
dotnet run --no-build --launch-profile http
~~~

Open http://localhost:5080 in a browser **inside the Windows VM**.
About is at http://localhost:5080/Home/About and Browse Lessons is at
http://localhost:5080/Lessons. Press Ctrl+C in PowerShell to stop the server.

The server must have a trusted TLS certificate matching YOUR_SERVER; use the connection
details supplied by the database owner. For Windows-integrated authentication against
a suitable remote server, use Integrated Security=True instead of User ID and Password.

For LocalDB only on a supported x64 Windows machine with LocalDB installed:

~~~powershell
$env:ConnectionStrings__LearningHubDB = 'Server=(localdb)\MSSQLLocalDB;Database=WAPP_G4;Integrated Security=True;Encrypt=True;TrustServerCertificate=True'
~~~

This LocalDB example is NOT the connection to use on this ARM VM. LocalDB's local
development certificate is the reason for the certificate setting in that example.

For optional local HTTPS, run dotnet dev-certs https --trust and then
dotnet run --no-build --launch-profile https; browse https://localhost:7080.

With no connection configured, the app still starts and About works.
Home and Browse deliberately return HTTP 503 with an honest unavailable message;
they do not silently substitute hard-coded lessons. SQL connection/query failures
are logged on the server and show the same public message.

## Troubleshooting: "No such host is known"

This means Windows could not resolve the SQL Server hostname. The example YOUR_SERVER
is a placeholder, not a real server. Replace it with the database owner's actual server
hostname; check VPN/network requirements with the team if that hostname is internal.
Adding EnableRetryOnFailure does not correct an invalid hostname.

In the same PowerShell window used to launch the application, inspect only the server
field without printing credentials:

~~~powershell
$connectionParts = [System.Data.Common.DbConnectionStringBuilder]::new()
$connectionParts.ConnectionString = $env:ConnectionStrings__LearningHubDB
$connectionParts['Server']
$connectionParts['Data Source']
~~~

After correcting the connection string, stop the app with Ctrl+C, run dotnet build,
and restart with dotnet run --no-build --launch-profile http. Environment changes in
another PowerShell window do not update an already-running application's configuration.

Both public controllers now handle SQL connection errors wrapped by EF Core as well as
direct SQL errors. Regression-tested with a deliberately unresolvable SQL hostname:
Home, Browse, and combined-filter URLs returned the friendly HTTP 503 page; About
returned HTTP 200. Build passed with zero warnings and errors. This verifies failure
handling, not a successful database connection.

## Editing the public pages

- Models/Lesson.cs: Id, Title, Summary, Content, Category, ImageUrl, CreatedAt.
- Data/AppDbContext.cs: SQL Server table mapping and DbSet<Lesson>.
- Controllers/HomeController.cs: three newest database lesson summaries, with Id as tie-breaker.
- Controllers/LessonsController.cs: trimmed search across Title/Summary plus category, combined
  with AND in an EF Core LINQ query. Search case sensitivity follows the database collation.
- Models/LessonCardViewModel.cs: SQL projection that excludes Content entirely.
- Views/Home/Index.cshtml: hero, introduction, featured lessons, calls to action.
- Views/Lessons/Index.cshtml: bookmarkable GET filters, retained inputs, cards, clear link,
  empty results, and guest guidance.
- Views/Home/About.cshtml: clearly marked editable mission, objectives, audience, scope.
- Views/Shared/_Layout.cshtml: semantic header/nav/main/footer and account placeholders.
- Views/Shared/_LessonCard.cshtml: shared summary card; no lesson viewer.
- wwwroot/css/site.css: the only public stylesheet, with colour variables and responsive rules.
- wwwroot/images: three local SVG illustrations, with no remote images or font dependencies.

## Verification and remaining limits

Completed in this VM:
- dotnet build: zero warnings, zero errors.
- Running app: About HTTP 200; CSS and all three images HTTP 200.
- Home/Browse, including filter URLs: honest HTTP 503 when database is not configured.
- /Lessons/Details/1: HTTP 404; no lesson viewer was introduced.
- Browser checks: About layout at 1280 and 390 pixels, no horizontal overflow; navigation
  reaches the unavailable page; guest account buttons are disabled and explained.
- Only the new project and additive SQL script were added; existing tracked files unchanged.

Not completed because no reachable SQL Server was supplied:
- Execution/rerun of the additive SQL script and inspection of the six stored rows.
- Live database results for featured lessons, search, category, combined filters, empty results.
- Visual inspection of Home and lesson cards populated by the database.
- Authenticated logout integration (intentionally outside this public-only scope).

After connecting and seeding an otherwise unchanged sample table, keep the server running
and open a second PowerShell window:

~~~powershell
Set-Location 'C:\Users\hassan\source\repos\LearningHub\LearningHub.Public'
powershell -NoProfile -File .\scripts\Verify-PublicPages.ps1
~~~

The read-only HTTP check script expects the six sample titles unchanged. It checks:
home's three featured titles; all six browse cards; search; category; matching and
conflicting combined filters; no results; unknown category; whitespace trimming;
retained filter fields; clear link; guest messages; no sample Content; and About sections.
It fails on HTTP 503 rather than reporting a false pass. Its syntax was checked, but the
database-dependent checks could not be run successfully here.

Expected baseline examples:

| URL | Expected sample result |
| --- | --- |
| / | Balanced plate, weekly planning, budget shopping (3 featured) |
| /Lessons | 6 lessons |
| /Lessons?search=balanced | Building a balanced plate |
| /Lessons?category=Nutrition%20Basics | 2 lessons |
| /Lessons?search=balanced&category=Nutrition%20Basics | Building a balanced plate |
| /Lessons?search=balanced&category=Meal%20Planning | No lessons found |
| /Lessons?search=zzzznomatch | No lessons found |

Also visually check home and browse at mobile width after connecting SQL Server.
The original Web Forms app has no project file and was not built or modified.

