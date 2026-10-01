using System.Linq.Expressions;

namespace LearningHub.Public.Models;

// Content is excluded from the SQL projection as well as the public views.
public class LessonCardViewModel
{
    public string Title { get; set; } = "";
    public string Summary { get; set; } = "";
    public string Category { get; set; } = "";
    public string ImageUrl { get; set; } = "";

    public static Expression<Func<Lesson, LessonCardViewModel>> Projection => lesson => new LessonCardViewModel
    {
        Title = lesson.Title,
        Summary = lesson.Summary,
        Category = lesson.Category,
        ImageUrl = lesson.ImageUrl
    };
}

