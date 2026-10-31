-- Meal builder sections: each ingredient belongs to one left-panel section.
--   BuilderSection 1 = Base (one per meal), 2 = Main ingredients, 3 = Toppings & sides.
--   ServedIn is only used by Base items and decides how the meal is shown:
--   on a plate, in a bowl, or as an open sandwich on a plate (bread bases).
-- Run after SeedPhase5Foods.sql. Safe to rerun; it only reassigns the 40 sample foods.
USE [WAPP_G4];
GO
IF COL_LENGTH('dbo.FoodItems', 'BuilderSection') IS NULL
    ALTER TABLE dbo.FoodItems ADD BuilderSection TINYINT NOT NULL
        CONSTRAINT DF_FoodItems_BuilderSection DEFAULT 2
        CONSTRAINT CK_FoodItems_BuilderSection CHECK (BuilderSection IN (1, 2, 3));
GO
IF COL_LENGTH('dbo.FoodItems', 'ServedIn') IS NULL
    ALTER TABLE dbo.FoodItems ADD ServedIn NVARCHAR(10) NULL;
GO
-- Recreated so databases that ran an earlier version of this script also allow 'Sandwich'.
IF OBJECT_ID('dbo.CK_FoodItems_ServedIn', 'C') IS NOT NULL
    ALTER TABLE dbo.FoodItems DROP CONSTRAINT CK_FoodItems_ServedIn;
ALTER TABLE dbo.FoodItems ADD CONSTRAINT CK_FoodItems_ServedIn
    CHECK (ServedIn IN (N'Plate', N'Bowl', N'Sandwich'));
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;

DECLARE @Sections TABLE (FoodName NVARCHAR(150), BuilderSection TINYINT, ServedIn NVARCHAR(10));
INSERT INTO @Sections (FoodName, BuilderSection, ServedIn) VALUES
    (N'White rice, cooked', 1, N'Plate'),
    (N'Brown rice, cooked', 1, N'Plate'),
    (N'Quinoa, cooked', 1, N'Plate'),
    (N'Pasta, cooked', 1, N'Plate'),
    (N'Whole-wheat bread', 1, N'Sandwich'),
    (N'Potato, boiled', 1, N'Plate'),
    (N'Sweet potato, raw', 1, N'Plate'),
    (N'Oatmeal, cooked with water', 1, N'Bowl'),
    (N'Broccoli, raw', 1, N'Bowl'),
    (N'Spinach, raw', 1, N'Bowl'),
    (N'Apple, raw with skin', 2, NULL),
    (N'Banana, raw', 2, NULL),
    (N'Orange, raw', 2, NULL),
    (N'Blueberries, raw', 2, NULL),
    (N'Strawberries, raw', 2, NULL),
    (N'Grapes, raw', 2, NULL),
    (N'Watermelon, raw', 2, NULL),
    (N'Pineapple, raw', 2, NULL),
    (N'Chicken breast, roasted', 2, NULL),
    (N'Salmon, cooked', 2, NULL),
    (N'Tuna, canned in water', 2, NULL),
    (N'Egg, hard-boiled', 2, NULL),
    (N'Tofu, firm', 2, NULL),
    (N'Carrots, raw', 2, NULL),
    (N'Tomato, raw', 2, NULL),
    (N'Cucumber, raw with peel', 2, NULL),
    (N'Sweet corn, cooked', 2, NULL),
    (N'Avocado, raw', 2, NULL),
    (N'Water, tap', 3, NULL),
    (N'Orange juice, raw', 3, NULL),
    (N'Whole milk', 3, NULL),
    (N'Skim milk', 3, NULL),
    (N'Plain whole-milk yogurt', 3, NULL),
    (N'Cheddar cheese', 3, NULL),
    (N'Black beans, cooked', 3, NULL),
    (N'Chickpeas, cooked', 3, NULL),
    (N'Lentils, cooked', 3, NULL),
    (N'Almonds', 3, NULL),
    (N'Peanut butter, unsalted', 3, NULL),
    (N'Olive oil', 3, NULL);

UPDATE f SET BuilderSection = s.BuilderSection, ServedIn = s.ServedIn
FROM dbo.FoodItems f JOIN @Sections s ON s.FoodName = f.FoodName;

COMMIT;
GO
