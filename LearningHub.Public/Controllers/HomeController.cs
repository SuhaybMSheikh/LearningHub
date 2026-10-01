using System.Diagnostics;
using LearningHub.Public.Data;
using LearningHub.Public.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace LearningHub.Public.Controllers;

public class HomeController(AppDbContext db, ILogger<HomeController> logger, PublicPreview preview) : Controller
{
    public async Task<IActionResult> Index(CancellationToken cancellationToken)
    {
        if (preview.Enabled)
            return View(preview.Featured());

        if (string.IsNullOrWhiteSpace(db.Database.GetConnectionString()))
            return DatabaseUnavailable();
        try
        {
            // Only the three newest summaries are sent to the public view.
            var featured = await db.Lessons.AsNoTracking()
                .OrderByDescending(lesson => lesson.CreatedAt).ThenBy(lesson => lesson.Id)
                .Select(LessonCardViewModel.Projection).Take(3).ToListAsync(cancellationToken);
            return View(featured);
        }
        catch (SqlException exception)
        {
            logger.LogError(exception, "Unable to load featured lessons.");
            return DatabaseUnavailable();
        }
        catch (InvalidOperationException exception) when (exception.InnerException is SqlException)
        {
            // EF Core can wrap connection failures in its execution strategy.
            logger.LogError(exception, "Unable to connect while loading featured lessons.");
            return DatabaseUnavailable();
        }
    }

    public IActionResult About() => View();

    private ViewResult DatabaseUnavailable()
    {
        Response.StatusCode = StatusCodes.Status503ServiceUnavailable;
        return View("DatabaseUnavailable");
    }

    [ResponseCache(Duration = 0, Location = ResponseCacheLocation.None, NoStore = true)]
    public IActionResult Error() => View(new ErrorViewModel
    {
        RequestId = Activity.Current?.Id ?? HttpContext.TraceIdentifier
    });
}

