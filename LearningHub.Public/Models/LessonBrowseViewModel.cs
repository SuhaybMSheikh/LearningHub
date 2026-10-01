namespace LearningHub.Public.Models;

public class LessonBrowseViewModel
{
    public string Search { get; set; } = "";
    public string Category { get; set; } = "";
    public List<string> Categories { get; set; } = [];
    public List<LessonCardViewModel> Lessons { get; set; } = [];
}

