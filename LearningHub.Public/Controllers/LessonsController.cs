using LearningHub.Public.Data;
using LearningHub.Public.Models;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;

namespace LearningHub.Public.Controllers;

public class LessonsController(AppDbContext db, ILogger<LessonsController> logger, PublicPreview preview) : Controller
{
    public async Task<IActionResult> Index(string? search, string? category, CancellationToken cancellationToken)
    {
        if (preview.Enabled)
            return View(preview.Browse(search, category));

        if (string.IsNullOrWhiteSpace(db.Database.GetConnectionString()))
            return DatabaseUnavailable();

        var model = new LessonBrowseViewModel
        {
            Search = search?.Trim() ?? "",
            Category = category?.Trim() ?? ""
        };
        try
        {
            // Compose both filters with AND before executing the database query.
            var lessons = db.Lessons.AsNoTracking();
            if (model.Search.Length > 0)
                lessons = lessons.Where(lesson => lesson.Title.Contains(model.Search)
                    || lesson.Summary.Contains(model.Search));
            if (model.Category.Length > 0)
                lessons = lessons.Where(lesson => lesson.Category == model.Category);

            model.Categories = await db.Lessons.AsNoTracking()
                .Select(lesson => lesson.Category).Distinct().OrderBy(name => name)
                .ToListAsync(cancellationToken);
            model.Lessons = await lessons.OrderBy(lesson => lesson.Title).ThenBy(lesson => lesson.Id)
                .Select(LessonCardViewModel.Projection).ToListAsync(cancellationToken);
            return View(model);
        }
        catch (SqlException exception)
        {
            logger.LogError(exception, "Unable to browse lessons.");
            return DatabaseUnavailable();
        }
        catch (InvalidOperationException exception) when (exception.InnerException is SqlException)
        {
            // Handle EF's SQL wrapper without hiding unrelated programming errors.
            logger.LogError(exception, "Unable to connect while browsing lessons.");
            return DatabaseUnavailable();
        }
    }

    private ViewResult DatabaseUnavailable()
    {
        Response.StatusCode = StatusCodes.Status503ServiceUnavailable;
        return View("DatabaseUnavailable");
    }
}

