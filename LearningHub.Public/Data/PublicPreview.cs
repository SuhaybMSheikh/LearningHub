using LearningHub.Public.Models;

namespace LearningHub.Public.Data;

// Explicit visual preview only. Normal profiles continue to use EF Core/SQL Server.
public class PublicPreview(IWebHostEnvironment environment, IConfiguration configuration)
{
    public bool Enabled => environment.IsDevelopment()
        && configuration.GetValue<bool>("PublicPreview:Enabled");

    // Same public summaries as the SQL seed, ordered newest first for featured cards.
    private static List<LessonCardViewModel> Samples() =>
    [
        new() { Title = "Building a balanced plate", Summary = "Explore the different food groups and how they can come together in an everyday meal.", Category = "Nutrition Basics", ImageUrl = "~/images/nutrition.svg" },
        new() { Title = "Plan a week of meals", Summary = "Turn a busy schedule into a simple meal plan and a practical shopping list.", Category = "Meal Planning", ImageUrl = "~/images/planning.svg" },
        new() { Title = "Shopping on a budget", Summary = "Build a budget-friendly shopping list by comparing prices and using what you already have.", Category = "Everyday Food Skills", ImageUrl = "~/images/shopping.svg" },
        new() { Title = "Reading food labels", Summary = "Get familiar with serving sizes, ingredient lists, and the information on a food label.", Category = "Nutrition Basics", ImageUrl = "~/images/nutrition.svg" },
        new() { Title = "Breakfast for busy mornings", Summary = "Explore breakfast ideas and plan ahead for mornings when time is short.", Category = "Meal Planning", ImageUrl = "~/images/planning.svg" },
        new() { Title = "Make the most of your ingredients", Summary = "Find ways to use ingredients across several meals and make your shopping go further.", Category = "Everyday Food Skills", ImageUrl = "~/images/shopping.svg" }
    ];

    public IReadOnlyList<LessonCardViewModel> Featured() => Samples().Take(3).ToList();

    public LessonBrowseViewModel Browse(string? search, string? category)
    {
        var model = new LessonBrowseViewModel
        {
            Search = search?.Trim() ?? "",
            Category = category?.Trim() ?? ""
        };
        var samples = Samples();
        model.Categories = samples.Select(lesson => lesson.Category).Distinct().OrderBy(name => name).ToList();
        model.Lessons = samples.Where(lesson =>
                (model.Search.Length == 0 || lesson.Title.Contains(model.Search, StringComparison.OrdinalIgnoreCase)
                    || lesson.Summary.Contains(model.Search, StringComparison.OrdinalIgnoreCase))
                && (model.Category.Length == 0 || lesson.Category == model.Category))
            .OrderBy(lesson => lesson.Title).ToList();
        return model;
    }
}
