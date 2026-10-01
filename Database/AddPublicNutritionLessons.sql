-- Run against the team's selected database using SSMS or another SQL Server query tool.
-- Additive setup: never drop tables, reset data, or overwrite an existing lesson.
SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF OBJECT_ID(N'dbo.NutritionLessons', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.NutritionLessons (
        Id INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        Title NVARCHAR(150) NOT NULL,
        Summary NVARCHAR(500) NOT NULL,
        Content NVARCHAR(MAX) NOT NULL,
        Category NVARCHAR(100) NOT NULL,
        ImageUrl NVARCHAR(500) NOT NULL,
        CreatedAt DATETIME2 NOT NULL
    );
END;

-- Reruns skip matching titles/categories and preserve any edits already made by the team.
INSERT INTO dbo.NutritionLessons (Title, Summary, Content, Category, ImageUrl, CreatedAt)
SELECT seed.Title, seed.Summary, seed.Content, seed.Category, seed.ImageUrl, seed.CreatedAt
FROM (VALUES
    (N'Building a balanced plate',
     N'Explore the different food groups and how they can come together in an everyday meal.',
     N'Sample lesson draft: identify vegetables, grains, and protein foods in a familiar meal. Sketch a varied plate and discuss the choices with your class.',
     N'Nutrition Basics', N'~/images/nutrition.svg', CONVERT(DATETIME2, '2026-09-06T00:00:00', 126)),
    (N'Reading food labels',
     N'Get familiar with serving sizes, ingredient lists, and the information on a food label.',
     N'Sample lesson draft: bring two packaged food labels. Identify serving size and ingredients, then compare the labels using the same quantity of food.',
     N'Nutrition Basics', N'~/images/nutrition.svg', CONVERT(DATETIME2, '2026-09-03T00:00:00', 126)),
    (N'Plan a week of meals',
     N'Turn a busy schedule into a simple meal plan and a practical shopping list.',
     N'Sample lesson draft: list the meals you need this week. Check your cupboard, choose dishes, and write a shopping list grouped by ingredient.',
     N'Meal Planning', N'~/images/planning.svg', CONVERT(DATETIME2, '2026-09-05T00:00:00', 126)),
    (N'Breakfast for busy mornings',
     N'Explore breakfast ideas and plan ahead for mornings when time is short.',
     N'Sample lesson draft: write down three breakfast options using ingredients you enjoy. Compare preparation time and decide what can be prepared ahead.',
     N'Meal Planning', N'~/images/planning.svg', CONVERT(DATETIME2, '2026-09-02T00:00:00', 126)),
    (N'Shopping on a budget',
     N'Build a budget-friendly shopping list by comparing prices and using what you already have.',
     N'Sample lesson draft: choose a sample shopping budget. Compare unit prices, check cupboard supplies, and revise a list to fit the budget.',
     N'Everyday Food Skills', N'~/images/shopping.svg', CONVERT(DATETIME2, '2026-09-04T00:00:00', 126)),
    (N'Make the most of your ingredients',
     N'Find ways to use ingredients across several meals and make your shopping go further.',
     N'Sample lesson draft: choose three ingredients and brainstorm meals that share them. Plan suitable quantities and discuss how to reduce unused ingredients.',
     N'Everyday Food Skills', N'~/images/shopping.svg', CONVERT(DATETIME2, '2026-09-01T00:00:00', 126))
) AS seed(Title, Summary, Content, Category, ImageUrl, CreatedAt)
WHERE NOT EXISTS (
    SELECT 1 FROM dbo.NutritionLessons AS existing WITH (UPDLOCK, HOLDLOCK)
    WHERE existing.Title = seed.Title AND existing.Category = seed.Category
);

COMMIT TRANSACTION;

