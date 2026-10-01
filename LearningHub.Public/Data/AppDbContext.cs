using LearningHub.Public.Models;
using Microsoft.EntityFrameworkCore;

namespace LearningHub.Public.Data;

public class AppDbContext(DbContextOptions<AppDbContext> options) : DbContext(options)
{
    public DbSet<Lesson> Lessons => Set<Lesson>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        // Follow the team's SQL-script workflow: Database/AddPublicNutritionLessons.sql.
        modelBuilder.Entity<Lesson>().ToTable("NutritionLessons", "dbo");
    }
}

