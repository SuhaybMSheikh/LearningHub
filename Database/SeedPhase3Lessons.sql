-- Optional Phase 3 sample lessons. Run after CreateDatabase.sql and SeedTestAccounts.sql.
-- These nine lessons were first entered through Admin/ManageResources.aspx.
-- Re-running adds only missing category names and lesson titles; existing edits are preserved.
USE [WAPP_G4];
GO
SET XACT_ABORT ON;
DECLARE @AuthorId VARCHAR(10) = (SELECT TOP 1 UserID FROM dbo.Users WHERE Role = N'Admin' ORDER BY UserID);
IF @AuthorId IS NULL THROW 51000, 'Create an admin account before seeding lessons.', 1;
BEGIN TRANSACTION;

IF NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE CategoryName = N'Healthy Eating Basics')
    INSERT INTO dbo.Categories (CategoryName) VALUES (N'Healthy Eating Basics');
IF NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE CategoryName = N'Food Choices')
    INSERT INTO dbo.Categories (CategoryName) VALUES (N'Food Choices');
IF NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE CategoryName = N'Food Safety')
    INSERT INTO dbo.Categories (CategoryName) VALUES (N'Food Safety');
IF NOT EXISTS (SELECT 1 FROM dbo.Categories WHERE CategoryName = N'Meal Planning')
    INSERT INTO dbo.Categories (CategoryName) VALUES (N'Meal Planning');

IF NOT EXISTS (SELECT 1 FROM dbo.LearningResources WHERE Title = N'Building a Balanced Plate')
    INSERT INTO dbo.LearningResources (Title, Description, CategoryID, CreatedBy)
    SELECT N'Building a Balanced Plate', N'A useful meal-planning check is to include foods from different groups: vegetables or fruit, grains, a protein food, and dairy or a fortified soy alternative when appropriate. Variety across the day matters more than making every meal identical.

Try this: add a vegetable to a familiar lunch and notice how the meal changes.
Source: USDA MyPlate, https://www.myplate.gov/', CategoryID, @AuthorId
    FROM dbo.Categories WHERE CategoryName = N'Healthy Eating Basics';

IF NOT EXISTS (SELECT 1 FROM dbo.LearningResources WHERE Title = N'Varying Vegetables and Fruit')
    INSERT INTO dbo.LearningResources (Title, Description, CategoryID, CreatedBy)
    SELECT N'Varying Vegetables and Fruit', N'Vegetables can be fresh, frozen, canned, dried, raw, or cooked. Different types offer different nutrients, so try changing the vegetables you choose through the week. Whole fruit can be a convenient snack alongside meals.

Try this: choose one vegetable you do not normally eat and add it to a meal.
Source: USDA MyPlate, https://www.myplate.gov/web/web/eat-healthy/vegetables', CategoryID, @AuthorId
    FROM dbo.Categories WHERE CategoryName = N'Food Choices';

IF NOT EXISTS (SELECT 1 FROM dbo.LearningResources WHERE Title = N'Choosing Whole Grains')
    INSERT INTO dbo.LearningResources (Title, Description, CategoryID, CreatedBy)
    SELECT N'Choosing Whole Grains', N'Whole-grain options include oatmeal, brown rice, and whole-wheat bread. MyPlate suggests making at least half your grains whole grains. You can start with one easy swap rather than changing every meal at once.

Try this: compare two bread labels and choose a whole-grain option for one sandwich.
Source: USDA MyPlate, https://www.myplate.gov/sites/default/files/2024-06/TipSheet-4-Make-Half-Your-Grains.pdf', CategoryID, @AuthorId
    FROM dbo.Categories WHERE CategoryName = N'Food Choices';

IF NOT EXISTS (SELECT 1 FROM dbo.LearningResources WHERE Title = N'Protein Foods and Variety')
    INSERT INTO dbo.LearningResources (Title, Description, CategoryID, CreatedBy)
    SELECT N'Protein Foods and Variety', N'Protein foods include beans, peas, lentils, eggs, nuts, seeds, soy foods, seafood, meat, and poultry. Choosing different foods from this group can bring different nutrients to your meals. Plant foods can be useful options as well as animal foods.

Try this: plan one meal with beans, lentils, or tofu as the protein food.
Source: USDA MyPlate, https://www.myplate.gov/web/web/eat-healthy/protein-foods', CategoryID, @AuthorId
    FROM dbo.Categories WHERE CategoryName = N'Food Choices';

IF NOT EXISTS (SELECT 1 FROM dbo.LearningResources WHERE Title = N'Reading a Nutrition Facts Label')
    INSERT INTO dbo.LearningResources (Title, Description, CategoryID, CreatedBy)
    SELECT N'Reading a Nutrition Facts Label', N'Start at serving size and servings per container. The calories and nutrients on a Nutrition Facts label apply to one serving. If you eat two servings, you consume twice the listed amounts. Compare products using the same serving amount.

Try this: check the serving size on two similar snacks before comparing them.
Source: US FDA, https://www.fda.gov/food/nutrition-facts-label/how-understand-and-use-nutrition-facts-label', CategoryID, @AuthorId
    FROM dbo.Categories WHERE CategoryName = N'Healthy Eating Basics';

IF NOT EXISTS (SELECT 1 FROM dbo.LearningResources WHERE Title = N'Understanding Added Sugars')
    INSERT INTO dbo.LearningResources (Title, Description, CategoryID, CreatedBy)
    SELECT N'Understanding Added Sugars', N'The Total Sugars line includes both naturally occurring and added sugars. The Added Sugars line shows sugars added during processing or preparation and is included within Total Sugars. Comparing labels can help you choose foods and drinks that fit your needs.

Try this: compare the Added Sugars line on two drinks.
Source: US FDA, https://www.fda.gov/food/nutrition-facts-label/added-sugars-nutrition-facts-label', CategoryID, @AuthorId
    FROM dbo.Categories WHERE CategoryName = N'Healthy Eating Basics';

IF NOT EXISTS (SELECT 1 FROM dbo.LearningResources WHERE Title = N'Hydration During the Day')
    INSERT INTO dbo.LearningResources (Title, Description, CategoryID, CreatedBy)
    SELECT N'Hydration During the Day', N'Water helps the body function normally and has no calories. Fluid needs vary with factors such as activity and hot weather, so there is no single amount that fits everyone. Plain water is a practical choice when you are thirsty.

Try this: keep a refillable bottle nearby during study sessions.
Source: US CDC, https://www.cdc.gov/healthy-weight-growth/water-healthy-drinks/index.html', CategoryID, @AuthorId
    FROM dbo.Categories WHERE CategoryName = N'Healthy Eating Basics';

IF NOT EXISTS (SELECT 1 FROM dbo.LearningResources WHERE Title = N'Clean, Separate, Cook, Chill')
    INSERT INTO dbo.LearningResources (Title, Description, CategoryID, CreatedBy)
    SELECT N'Clean, Separate, Cook, Chill', N'Four basic food-safety steps are clean, separate, cook, and chill. Wash hands and surfaces, keep raw meat apart from ready-to-eat food, cook food to a safe temperature, and refrigerate perishable food promptly.

Try this: use separate boards or plates for raw meat and foods that are ready to eat.
Source: FoodSafety.gov, https://www.foodsafety.gov/keep-food-safe/4-steps-to-food-safety', CategoryID, @AuthorId
    FROM dbo.Categories WHERE CategoryName = N'Food Safety';

IF NOT EXISTS (SELECT 1 FROM dbo.LearningResources WHERE Title = N'Planning Meals on a Budget')
    INSERT INTO dbo.LearningResources (Title, Description, CategoryID, CreatedBy)
    SELECT N'Planning Meals on a Budget', N'Before shopping, look at what is already in your fridge, freezer, and cupboards. Plan a few meals around those foods, write a shopping list, and consider using leftovers. A mix of fresh, frozen, and shelf-stable foods can help reduce waste.

Try this: plan two meals using ingredients you already own.
Source: USDA MyPlate, https://www.myplate.gov/eathealthy/budget/budget-weekly-meals', CategoryID, @AuthorId
    FROM dbo.Categories WHERE CategoryName = N'Meal Planning';

COMMIT;
GO
