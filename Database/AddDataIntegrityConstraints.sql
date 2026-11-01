-- Data-integrity rules enforced by the database itself (CHECK, UNIQUE and FOREIGN KEY constraints).
-- The website already validates these values; these rules are a second line of defence so that
-- bad data cannot be saved even by a bug or by editing the database directly.
-- Run after all other migrations (including AddMealPlanItemNutrition.sql). Safe to rerun.
USE [WAPP_G4];
GO
SET XACT_ABORT ON;
BEGIN TRANSACTION;

-- 1. Stop (and change nothing) if existing data would break one of the rules below.
IF EXISTS (SELECT 1 FROM dbo.FoodItems WHERE Calories < 0 OR ProteinGrams < 0 OR CarbsGrams < 0 OR FatGrams < 0)
    THROW 52001, 'FoodItems contains negative nutrition values. Fix them, then rerun this script.', 1;
IF EXISTS (SELECT 1 FROM dbo.Submissions WHERE Score NOT BETWEEN 0 AND 100)
    THROW 52002, 'Submissions contains scores outside 0-100. Fix them, then rerun this script.', 1;
IF EXISTS (SELECT 1 FROM dbo.Users WHERE Role NOT IN (N'Student', N'Admin', N'Member'))
    THROW 52003, 'Users contains an unknown role. Fix it, then rerun this script.', 1;
IF EXISTS (SELECT CategoryName FROM dbo.Categories GROUP BY CategoryName HAVING COUNT(*) > 1)
    THROW 52004, 'Two lesson categories have the same name. Rename one, then rerun this script.', 1;
IF EXISTS (SELECT CategoryName FROM dbo.FoodCategories GROUP BY CategoryName HAVING COUNT(*) > 1)
    THROW 52005, 'Two food categories have the same name. Rename one, then rerun this script.', 1;
IF EXISTS (SELECT 1 FROM dbo.FoodItems GROUP BY FoodCategoryID, FoodName HAVING COUNT(*) > 1)
    THROW 52006, 'A food category contains the same food twice. Rename one, then rerun this script.', 1;
IF EXISTS (SELECT 1 FROM dbo.Enrollments GROUP BY UserID, ResourceID HAVING COUNT(*) > 1)
    THROW 52007, 'A student has two progress rows for the same lesson. Remove one, then rerun this script.', 1;
IF EXISTS (SELECT 1 FROM dbo.MealPlanItems GROUP BY MealPlanID, FoodItemID HAVING COUNT(*) > 1)
    THROW 52008, 'A meal plan lists the same food twice. Merge them, then rerun this script.', 1;

-- 2. CHECK rules: values must make sense.
IF OBJECT_ID('dbo.CK_FoodItems_NonNegative', 'C') IS NULL
    ALTER TABLE dbo.FoodItems ADD CONSTRAINT CK_FoodItems_NonNegative
        CHECK (Calories >= 0 AND ProteinGrams >= 0 AND CarbsGrams >= 0 AND FatGrams >= 0);
IF OBJECT_ID('dbo.CK_MealPlanItems_NonNegative', 'C') IS NULL AND COL_LENGTH('dbo.MealPlanItems', 'Calories') IS NOT NULL
    EXEC(N'ALTER TABLE dbo.MealPlanItems ADD CONSTRAINT CK_MealPlanItems_NonNegative
        CHECK (Calories >= 0 AND ProteinGrams >= 0 AND CarbsGrams >= 0 AND FatGrams >= 0);');
IF OBJECT_ID('dbo.CK_Submissions_Score', 'C') IS NULL
    ALTER TABLE dbo.Submissions ADD CONSTRAINT CK_Submissions_Score CHECK (Score BETWEEN 0 AND 100);
-- 'Member' is the old name for Student and is still accepted for existing accounts.
IF OBJECT_ID('dbo.CK_Users_Role', 'C') IS NULL
    ALTER TABLE dbo.Users ADD CONSTRAINT CK_Users_Role CHECK (Role IN (N'Student', N'Admin', N'Member'));
IF OBJECT_ID('dbo.CK_Categories_Name', 'C') IS NULL
    ALTER TABLE dbo.Categories ADD CONSTRAINT CK_Categories_Name CHECK (LEN(CategoryName) > 0);
IF OBJECT_ID('dbo.CK_FoodCategories_Name', 'C') IS NULL
    ALTER TABLE dbo.FoodCategories ADD CONSTRAINT CK_FoodCategories_Name CHECK (LEN(CategoryName) > 0);

-- 3. UNIQUE rules: no duplicates. The columns use a case-insensitive collation,
--    so "fruit" and "Fruit" count as the same name.
IF OBJECT_ID('dbo.UQ_Categories_Name', 'UQ') IS NULL
    ALTER TABLE dbo.Categories ADD CONSTRAINT UQ_Categories_Name UNIQUE (CategoryName);
IF OBJECT_ID('dbo.UQ_FoodCategories_Name', 'UQ') IS NULL
    ALTER TABLE dbo.FoodCategories ADD CONSTRAINT UQ_FoodCategories_Name UNIQUE (CategoryName);
IF OBJECT_ID('dbo.UQ_FoodItems_CategoryFood', 'UQ') IS NULL
    ALTER TABLE dbo.FoodItems ADD CONSTRAINT UQ_FoodItems_CategoryFood UNIQUE (FoodCategoryID, FoodName);
IF OBJECT_ID('dbo.UQ_Enrollments_UserLesson', 'UQ') IS NULL
    ALTER TABLE dbo.Enrollments ADD CONSTRAINT UQ_Enrollments_UserLesson UNIQUE (UserID, ResourceID);
IF OBJECT_ID('dbo.UQ_MealPlanItems_PlanFood', 'UQ') IS NULL
    ALTER TABLE dbo.MealPlanItems ADD CONSTRAINT UQ_MealPlanItems_PlanFood UNIQUE (MealPlanID, FoodItemID);

-- 4. FOREIGN KEY: a lesson image/video block must point at media that exists.
IF OBJECT_ID('dbo.LessonBlocks', 'U') IS NOT NULL AND OBJECT_ID('dbo.FK_LessonBlocks_LessonMedia', 'F') IS NULL
    EXEC(N'ALTER TABLE dbo.LessonBlocks ADD CONSTRAINT FK_LessonBlocks_LessonMedia
        FOREIGN KEY (MediaID) REFERENCES dbo.LessonMedia(MediaID);');

COMMIT;
GO
