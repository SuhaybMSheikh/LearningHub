-- Optional Phase 5 sample foods: 40 USDA FoodData Central SR Legacy foods.
-- Source: https://fdc.nal.usda.gov/download-datasets/ (April 2018 SR Legacy CSV).
-- Nutrients are USDA values per 100 g of the named food/preparation.
-- Calories = nutrient 1008; protein = 1003; carbohydrate = 1005; fat = 1004.
-- FDC IDs on each row identify the exact source record. Values can vary in real foods.
-- Run after CreateDatabase.sql or AddPhase1MealTables.sql. Safe to rerun.
USE [WAPP_G4];
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;

IF NOT EXISTS (SELECT 1 FROM dbo.FoodCategories WHERE CategoryName = N'Fruit')
    INSERT INTO dbo.FoodCategories (CategoryName) VALUES (N'Fruit');
IF NOT EXISTS (SELECT 1 FROM dbo.FoodCategories WHERE CategoryName = N'Vegetables')
    INSERT INTO dbo.FoodCategories (CategoryName) VALUES (N'Vegetables');
IF NOT EXISTS (SELECT 1 FROM dbo.FoodCategories WHERE CategoryName = N'Grains')
    INSERT INTO dbo.FoodCategories (CategoryName) VALUES (N'Grains');
IF NOT EXISTS (SELECT 1 FROM dbo.FoodCategories WHERE CategoryName = N'Protein Foods')
    INSERT INTO dbo.FoodCategories (CategoryName) VALUES (N'Protein Foods');
IF NOT EXISTS (SELECT 1 FROM dbo.FoodCategories WHERE CategoryName = N'Dairy')
    INSERT INTO dbo.FoodCategories (CategoryName) VALUES (N'Dairy');
IF NOT EXISTS (SELECT 1 FROM dbo.FoodCategories WHERE CategoryName = N'Oils, Nuts & Spreads')
    INSERT INTO dbo.FoodCategories (CategoryName) VALUES (N'Oils, Nuts & Spreads');
IF NOT EXISTS (SELECT 1 FROM dbo.FoodCategories WHERE CategoryName = N'Drinks')
    INSERT INTO dbo.FoodCategories (CategoryName) VALUES (N'Drinks');

DECLARE @FoodSeed TABLE (CategoryName NVARCHAR(100), FoodName NVARCHAR(150),
    ServingDescription NVARCHAR(100), Calories DECIMAL(10,2), ProteinGrams DECIMAL(10,2),
    CarbsGrams DECIMAL(10,2), FatGrams DECIMAL(10,2));
INSERT INTO @FoodSeed (CategoryName, FoodName, ServingDescription, Calories, ProteinGrams, CarbsGrams, FatGrams) VALUES
    (N'Fruit', N'Apple, raw with skin', N'100 g', 52, 0.26, 13.81, 0.17), -- FDC 171688
    (N'Fruit', N'Banana, raw', N'100 g', 89, 1.09, 22.84, 0.33), -- FDC 173944
    (N'Fruit', N'Orange, raw', N'100 g', 47, 0.94, 11.75, 0.12), -- FDC 169097
    (N'Fruit', N'Blueberries, raw', N'100 g', 57, 0.74, 14.49, 0.33), -- FDC 171711
    (N'Fruit', N'Strawberries, raw', N'100 g', 32, 0.67, 7.68, 0.3), -- FDC 167762
    (N'Fruit', N'Grapes, raw', N'100 g', 69, 0.72, 18.1, 0.16), -- FDC 174683
    (N'Fruit', N'Watermelon, raw', N'100 g', 30, 0.61, 7.55, 0.15), -- FDC 167765
    (N'Fruit', N'Pineapple, raw', N'100 g', 50, 0.54, 13.12, 0.12), -- FDC 169124
    (N'Vegetables', N'Carrots, raw', N'100 g', 41, 0.93, 9.58, 0.24), -- FDC 170393
    (N'Vegetables', N'Broccoli, raw', N'100 g', 34, 2.82, 6.64, 0.37), -- FDC 170379
    (N'Vegetables', N'Spinach, raw', N'100 g', 23, 2.86, 3.63, 0.39), -- FDC 168462
    (N'Vegetables', N'Tomato, raw', N'100 g', 18, 0.88, 3.89, 0.2), -- FDC 170457
    (N'Vegetables', N'Potato, boiled', N'100 g', 87, 1.87, 20.13, 0.1), -- FDC 170438
    (N'Vegetables', N'Sweet potato, raw', N'100 g', 86, 1.57, 20.12, 0.05), -- FDC 168482
    (N'Vegetables', N'Cucumber, raw with peel', N'100 g', 15, 0.65, 3.63, 0.11), -- FDC 168409
    (N'Vegetables', N'Sweet corn, cooked', N'100 g', 81, 2.55, 19.3, 0.67), -- FDC 168399
    (N'Grains', N'Oatmeal, cooked with water', N'100 g', 71, 2.54, 12, 1.52), -- FDC 171675
    (N'Grains', N'Brown rice, cooked', N'100 g', 123, 2.74, 25.58, 0.97), -- FDC 169704
    (N'Grains', N'White rice, cooked', N'100 g', 130, 2.69, 28.17, 0.28), -- FDC 168935
    (N'Grains', N'Whole-wheat bread', N'100 g', 252, 12.45, 42.71, 3.5), -- FDC 172688
    (N'Grains', N'Pasta, cooked', N'100 g', 158, 5.8, 30.86, 0.93), -- FDC 168928
    (N'Grains', N'Quinoa, cooked', N'100 g', 120, 4.4, 21.3, 1.92), -- FDC 168917
    (N'Protein Foods', N'Egg, hard-boiled', N'100 g', 155, 12.58, 1.12, 10.61), -- FDC 173424
    (N'Protein Foods', N'Chicken breast, roasted', N'100 g', 165, 31.02, 0, 3.57), -- FDC 171477
    (N'Protein Foods', N'Salmon, cooked', N'100 g', 206, 22.1, 0, 12.35), -- FDC 175168
    (N'Protein Foods', N'Tuna, canned in water', N'100 g', 116, 25.51, 0, 0.82), -- FDC 171986
    (N'Protein Foods', N'Tofu, firm', N'100 g', 78, 9.04, 2.85, 4.17), -- FDC 172448
    (N'Protein Foods', N'Lentils, cooked', N'100 g', 116, 9.02, 20.13, 0.38), -- FDC 172421
    (N'Protein Foods', N'Black beans, cooked', N'100 g', 132, 8.86, 23.71, 0.54), -- FDC 173735
    (N'Protein Foods', N'Chickpeas, cooked', N'100 g', 164, 8.86, 27.42, 2.59), -- FDC 173757
    (N'Dairy', N'Whole milk', N'100 g', 61, 3.15, 4.8, 3.25), -- FDC 171265
    (N'Dairy', N'Skim milk', N'100 g', 34, 3.37, 4.96, 0.08), -- FDC 171269
    (N'Dairy', N'Plain whole-milk yogurt', N'100 g', 61, 3.47, 4.66, 3.25), -- FDC 171284
    (N'Dairy', N'Cheddar cheese', N'100 g', 403, 22.87, 3.37, 33.31), -- FDC 173414
    (N'Oils, Nuts & Spreads', N'Olive oil', N'100 g', 884, 0, 0, 100), -- FDC 171413
    (N'Oils, Nuts & Spreads', N'Almonds', N'100 g', 579, 21.15, 21.55, 49.93), -- FDC 170567
    (N'Oils, Nuts & Spreads', N'Peanut butter, unsalted', N'100 g', 598, 22.21, 22.31, 51.36), -- FDC 172470
    (N'Oils, Nuts & Spreads', N'Avocado, raw', N'100 g', 160, 2, 8.53, 14.66), -- FDC 171705
    (N'Drinks', N'Water, tap', N'100 g', 0, 0, 0, 0), -- FDC 173647
    (N'Drinks', N'Orange juice, raw', N'100 g', 45, 0.7, 10.4, 0.2); -- FDC 169098

INSERT INTO dbo.FoodItems (FoodCategoryID, FoodName, ServingDescription, Calories, ProteinGrams, CarbsGrams, FatGrams)
SELECT c.FoodCategoryID, s.FoodName, s.ServingDescription, s.Calories, s.ProteinGrams, s.CarbsGrams, s.FatGrams
FROM @FoodSeed s JOIN dbo.FoodCategories c ON c.CategoryName = s.CategoryName
WHERE NOT EXISTS (SELECT 1 FROM dbo.FoodItems f
                  WHERE f.FoodCategoryID = c.FoodCategoryID AND f.FoodName = s.FoodName);

COMMIT;
GO
