-- Optional Phase 4 true/false quizzes. Run after SeedPhase3Lessons.sql.
-- The questions were first added through Admin/ManageQuizzes.aspx.
-- Re-running keeps existing quizzes, questions, and student results.
USE [WAPP_G4];
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @QuizSeed TABLE (LessonTitle NVARCHAR(150), QuizTitle NVARCHAR(150));
INSERT INTO @QuizSeed (LessonTitle, QuizTitle) VALUES
    (N'Building a Balanced Plate', N'Check: Building a Balanced Plate'),
    (N'Varying Vegetables and Fruit', N'Check: Varying Vegetables and Fruit'),
    (N'Choosing Whole Grains', N'Check: Choosing Whole Grains'),
    (N'Protein Foods and Variety', N'Check: Protein Foods and Variety'),
    (N'Reading a Nutrition Facts Label', N'Check: Reading a Nutrition Facts Label'),
    (N'Understanding Added Sugars', N'Check: Understanding Added Sugars'),
    (N'Hydration During the Day', N'Check: Hydration During the Day'),
    (N'Clean, Separate, Cook, Chill', N'Check: Clean, Separate, Cook, Chill'),
    (N'Planning Meals on a Budget', N'Check: Planning Meals on a Budget');
INSERT INTO dbo.Assessments (ResourceID, Title)
SELECT r.ResourceID, seed.QuizTitle
FROM @QuizSeed seed JOIN dbo.LearningResources r ON r.Title = seed.LessonTitle
WHERE NOT EXISTS (SELECT 1 FROM dbo.Assessments a WHERE a.ResourceID = r.ResourceID);

DECLARE @QuestionSeed TABLE (LessonTitle NVARCHAR(150), QuestionText NVARCHAR(500), CorrectAnswer NVARCHAR(500));
INSERT INTO @QuestionSeed (LessonTitle, QuestionText, CorrectAnswer) VALUES
    (N'Building a Balanced Plate', N'Choosing foods from different food groups can add variety across the day.', N'True'),
    (N'Building a Balanced Plate', N'Every balanced meal must contain exactly the same foods.', N'False'),
    (N'Building a Balanced Plate', N'Adding a vegetable to a familiar lunch is one way to add variety.', N'True'),
    (N'Varying Vegetables and Fruit', N'Frozen vegetables can count as vegetables.', N'True'),
    (N'Varying Vegetables and Fruit', N'Only raw vegetables belong in the vegetable group.', N'False'),
    (N'Varying Vegetables and Fruit', N'Trying different vegetables through the week adds variety.', N'True'),
    (N'Choosing Whole Grains', N'Oatmeal and brown rice are whole-grain options.', N'True'),
    (N'Choosing Whole Grains', N'MyPlate suggests making at least half your grains whole grains.', N'True'),
    (N'Choosing Whole Grains', N'A whole-grain swap requires changing every meal at once.', N'False'),
    (N'Protein Foods and Variety', N'Beans, lentils, eggs, nuts, and tofu can be protein foods.', N'True'),
    (N'Protein Foods and Variety', N'Protein foods are only meat and poultry.', N'False'),
    (N'Protein Foods and Variety', N'Different protein foods can provide different nutrients.', N'True'),
    (N'Reading a Nutrition Facts Label', N'Nutrition Facts values usually describe one serving.', N'True'),
    (N'Reading a Nutrition Facts Label', N'Eating two servings gives only the calories listed for one serving.', N'False'),
    (N'Reading a Nutrition Facts Label', N'Serving size helps you compare similar products.', N'True'),
    (N'Understanding Added Sugars', N'Added Sugars is included within Total Sugars on the label.', N'True'),
    (N'Understanding Added Sugars', N'Total Sugars lists only sugar added during processing.', N'False'),
    (N'Understanding Added Sugars', N'The Added Sugars line can help compare two drinks.', N'True'),
    (N'Hydration During the Day', N'Plain water has no calories.', N'True'),
    (N'Hydration During the Day', N'Everyone needs exactly the same amount of water every day.', N'False'),
    (N'Hydration During the Day', N'Activity and hot weather can affect fluid needs.', N'True'),
    (N'Clean, Separate, Cook, Chill', N'Clean, separate, cook, and chill are basic food-safety steps.', N'True'),
    (N'Clean, Separate, Cook, Chill', N'Raw meat should be kept apart from ready-to-eat food.', N'True'),
    (N'Clean, Separate, Cook, Chill', N'Perishable food can be left out indefinitely if it was cooked.', N'False'),
    (N'Planning Meals on a Budget', N'Checking the pantry before shopping can help with meal planning.', N'True'),
    (N'Planning Meals on a Budget', N'A shopping list can help organize a grocery trip.', N'True'),
    (N'Planning Meals on a Budget', N'Leftovers can never be used in a meal plan.', N'False');
INSERT INTO dbo.Questions (AssessmentID, QuestionText, CorrectAnswer)
SELECT a.AssessmentID, seed.QuestionText, seed.CorrectAnswer
FROM @QuestionSeed seed
JOIN dbo.LearningResources r ON r.Title = seed.LessonTitle
JOIN dbo.Assessments a ON a.ResourceID = r.ResourceID
WHERE NOT EXISTS (SELECT 1 FROM dbo.Questions q
                  WHERE q.AssessmentID = a.AssessmentID AND q.QuestionText = seed.QuestionText);

COMMIT;
GO
