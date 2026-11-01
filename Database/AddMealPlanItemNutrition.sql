-- Keeps saved meal-plan totals fixed: each MealPlanItems row stores the food's nutrition
-- values at the moment the plan was saved, so later Admin edits to a food do not change old plans.
-- Run after AddPhase1MealTables.sql. Safe to rerun.
USE [WAPP_G4];
GO
IF COL_LENGTH('dbo.MealPlanItems', 'Calories') IS NULL
    ALTER TABLE dbo.MealPlanItems ADD Calories DECIMAL(10,2) NULL, ProteinGrams DECIMAL(10,2) NULL,
        CarbsGrams DECIMAL(10,2) NULL, FatGrams DECIMAL(10,2) NULL;
GO
-- Existing plans: copy today's food values once (their earlier values were never stored).
UPDATE i SET Calories = f.Calories, ProteinGrams = f.ProteinGrams, CarbsGrams = f.CarbsGrams, FatGrams = f.FatGrams
FROM dbo.MealPlanItems i JOIN dbo.FoodItems f ON f.FoodItemID = i.FoodItemID
WHERE i.Calories IS NULL;
GO
-- Every row now has values, so they can be required from here on.
ALTER TABLE dbo.MealPlanItems ALTER COLUMN Calories DECIMAL(10,2) NOT NULL;
ALTER TABLE dbo.MealPlanItems ALTER COLUMN ProteinGrams DECIMAL(10,2) NOT NULL;
ALTER TABLE dbo.MealPlanItems ALTER COLUMN CarbsGrams DECIMAL(10,2) NOT NULL;
ALTER TABLE dbo.MealPlanItems ALTER COLUMN FatGrams DECIMAL(10,2) NOT NULL;
GO
