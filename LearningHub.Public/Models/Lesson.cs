using System.ComponentModel.DataAnnotations;

namespace LearningHub.Public.Models;

public class Lesson
{
    public int Id { get; set; }
    [MaxLength(150)]
    public string Title { get; set; } = "";
    [MaxLength(500)]
    public string Summary { get; set; } = "";
    public string Content { get; set; } = "";
    [MaxLength(100)]
    public string Category { get; set; } = "";
    [MaxLength(500)]
    public string ImageUrl { get; set; } = "";
    public DateTime CreatedAt { get; set; }
}

