-- Run this once on an existing WAPP_G4 database after any UserID migration.
-- New installations get these tables from CreateDatabase.sql.
USE [WAPP_G4];
GO
IF OBJECT_ID('dbo.FoodCategories', 'U') IS NULL
    CREATE TABLE dbo.FoodCategories (
        FoodCategoryID INT IDENTITY(1,1) PRIMARY KEY,
        CategoryName NVARCHAR(100) NOT NULL
    );
GO
IF OBJECT_ID('dbo.FoodItems', 'U') IS NULL
    CREATE TABLE dbo.FoodItems (
        FoodItemID INT IDENTITY(1,1) PRIMARY KEY,
        FoodCategoryID INT NOT NULL FOREIGN KEY REFERENCES dbo.FoodCategories(FoodCategoryID),
        FoodName NVARCHAR(150) NOT NULL,
        ServingDescription NVARCHAR(100) NULL,
        Calories DECIMAL(10,2) NOT NULL DEFAULT 0,
        ProteinGrams DECIMAL(10,2) NOT NULL DEFAULT 0,
        CarbsGrams DECIMAL(10,2) NOT NULL DEFAULT 0,
        FatGrams DECIMAL(10,2) NOT NULL DEFAULT 0
    );
GO
IF OBJECT_ID('dbo.MealPlans', 'U') IS NULL
    CREATE TABLE dbo.MealPlans (
        MealPlanID INT IDENTITY(1,1) PRIMARY KEY,
        UserID VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES dbo.Users(UserID),
        PlanName NVARCHAR(150) NOT NULL,
        DateCreated DATETIME NOT NULL DEFAULT GETDATE()
    );
GO
IF OBJECT_ID('dbo.MealPlanItems', 'U') IS NULL
    CREATE TABLE dbo.MealPlanItems (
        MealPlanItemID INT IDENTITY(1,1) PRIMARY KEY,
        MealPlanID INT NOT NULL FOREIGN KEY REFERENCES dbo.MealPlans(MealPlanID),
        FoodItemID INT NOT NULL FOREIGN KEY REFERENCES dbo.FoodItems(FoodItemID),
        Servings DECIMAL(8,2) NOT NULL CHECK (Servings > 0)
    );
GO