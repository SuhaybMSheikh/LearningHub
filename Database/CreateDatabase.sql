-- =========================================================
-- LearningHub Database Schema
-- Owner: Member D (Admin & Content Management section)
-- Run this against your SQL Server / LocalDB instance to create the DB structure.
-- Rename table/column names to fit your group's chosen topic if needed.
-- =========================================================

CREATE SEQUENCE dbo.UserIdSequence AS INT
    START WITH 1 INCREMENT BY 1 MINVALUE 1 MAXVALUE 2147483647 NO CYCLE NO CACHE;
GO

CREATE TABLE Users (
    UserID          VARCHAR(10) NOT NULL PRIMARY KEY
                    CONSTRAINT DF_Users_UserID DEFAULT (FORMAT(NEXT VALUE FOR dbo.UserIdSequence, '000', 'en-US')),
    FullName        NVARCHAR(100)   NOT NULL,
    Email           NVARCHAR(150)   NOT NULL UNIQUE,
    PasswordHash    NVARCHAR(256)   NOT NULL,
    Role            NVARCHAR(20)    NOT NULL DEFAULT 'Student', -- Student / Admin (legacy Member supported)
    DateRegistered  DATETIME        NOT NULL DEFAULT GETDATE(),
    CONSTRAINT CK_Users_UserID_Format CHECK (
        TRY_CONVERT(INT, UserID) IS NOT NULL AND TRY_CONVERT(INT, UserID) > 0
        AND UserID = FORMAT(TRY_CONVERT(INT, UserID), '000', 'en-US')),
    CONSTRAINT CK_Users_Role CHECK (Role IN (N'Student', N'Admin', N'Member'))
);

CREATE TABLE Categories (
    CategoryID      INT IDENTITY(1,1) PRIMARY KEY,
    CategoryName    NVARCHAR(100)   NOT NULL,
    CONSTRAINT CK_Categories_Name CHECK (LEN(CategoryName) > 0),
    CONSTRAINT UQ_Categories_Name UNIQUE (CategoryName)
);

CREATE TABLE LearningResources (
    ResourceID      INT IDENTITY(1,1) PRIMARY KEY,
    Title           NVARCHAR(150)   NOT NULL,
    Description     NVARCHAR(MAX)   NULL,
    CategoryID      INT             NOT NULL FOREIGN KEY REFERENCES Categories(CategoryID),
    CreatedBy       VARCHAR(10)     NOT NULL FOREIGN KEY REFERENCES Users(UserID),
    DateCreated     DATETIME        NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Enrollments (
    EnrollmentID    INT IDENTITY(1,1) PRIMARY KEY,
    UserID          VARCHAR(10)     NOT NULL FOREIGN KEY REFERENCES Users(UserID),
    ResourceID      INT             NOT NULL FOREIGN KEY REFERENCES LearningResources(ResourceID),
    DateEnrolled    DATETIME        NOT NULL DEFAULT GETDATE(),
    ProgressStatus  NVARCHAR(30)    NOT NULL DEFAULT 'Not Started',
    CONSTRAINT UQ_Enrollments_UserLesson UNIQUE (UserID, ResourceID)
);

CREATE TABLE Assessments (
    AssessmentID    INT IDENTITY(1,1) PRIMARY KEY,
    ResourceID      INT             NOT NULL FOREIGN KEY REFERENCES LearningResources(ResourceID),
    Title           NVARCHAR(150)   NOT NULL
);

CREATE TABLE Questions (
    QuestionID      INT IDENTITY(1,1) PRIMARY KEY,
    AssessmentID    INT             NOT NULL FOREIGN KEY REFERENCES Assessments(AssessmentID),
    QuestionText    NVARCHAR(MAX)   NOT NULL,
    CorrectAnswer   NVARCHAR(500)   NOT NULL
);

CREATE TABLE Submissions (
    SubmissionID    INT IDENTITY(1,1) PRIMARY KEY,
    UserID          VARCHAR(10)     NOT NULL FOREIGN KEY REFERENCES Users(UserID),
    AssessmentID    INT             NOT NULL FOREIGN KEY REFERENCES Assessments(AssessmentID),
    Score           INT             NOT NULL DEFAULT 0,
    DateSubmitted   DATETIME        NOT NULL DEFAULT GETDATE(),
    CONSTRAINT CK_Submissions_Score CHECK (Score BETWEEN 0 AND 100)
);

CREATE TABLE DiscussionPosts (
    PostID          INT IDENTITY(1,1) PRIMARY KEY,
    UserID          VARCHAR(10)     NOT NULL FOREIGN KEY REFERENCES Users(UserID),
    ResourceID      INT             NOT NULL FOREIGN KEY REFERENCES LearningResources(ResourceID),
    Content         NVARCHAR(MAX)   NOT NULL,
    DatePosted      DATETIME        NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Comments (
    CommentID       INT IDENTITY(1,1) PRIMARY KEY,
    PostID          INT             NOT NULL FOREIGN KEY REFERENCES DiscussionPosts(PostID),
    UserID          VARCHAR(10)     NOT NULL FOREIGN KEY REFERENCES Users(UserID),
    Content         NVARCHAR(MAX)   NOT NULL,
    DatePosted      DATETIME        NOT NULL DEFAULT GETDATE()
);
CREATE TABLE FoodCategories (
    FoodCategoryID INT IDENTITY(1,1) PRIMARY KEY,
    CategoryName NVARCHAR(100) NOT NULL,
    CONSTRAINT CK_FoodCategories_Name CHECK (LEN(CategoryName) > 0),
    CONSTRAINT UQ_FoodCategories_Name UNIQUE (CategoryName)
);

CREATE TABLE FoodItems (
    FoodItemID INT IDENTITY(1,1) PRIMARY KEY,
    FoodCategoryID INT NOT NULL FOREIGN KEY REFERENCES FoodCategories(FoodCategoryID),
    FoodName NVARCHAR(150) NOT NULL,
    ServingDescription NVARCHAR(100) NULL,
    Calories DECIMAL(10,2) NOT NULL DEFAULT 0,
    ProteinGrams DECIMAL(10,2) NOT NULL DEFAULT 0,
    CarbsGrams DECIMAL(10,2) NOT NULL DEFAULT 0,
    FatGrams DECIMAL(10,2) NOT NULL DEFAULT 0,
    -- Meal builder section: 1 = Base, 2 = Main ingredients, 3 = Toppings & sides.
    BuilderSection TINYINT NOT NULL CONSTRAINT DF_FoodItems_BuilderSection DEFAULT 2
        CONSTRAINT CK_FoodItems_BuilderSection CHECK (BuilderSection IN (1, 2, 3)),
    -- Base items only: served on a plate, in a bowl, or as an open sandwich (bread bases).
    ServedIn NVARCHAR(10) NULL CONSTRAINT CK_FoodItems_ServedIn CHECK (ServedIn IN (N'Plate', N'Bowl', N'Sandwich')),
    CONSTRAINT CK_FoodItems_NonNegative CHECK (Calories >= 0 AND ProteinGrams >= 0 AND CarbsGrams >= 0 AND FatGrams >= 0),
    CONSTRAINT UQ_FoodItems_CategoryFood UNIQUE (FoodCategoryID, FoodName)
);

CREATE TABLE MealPlans (
    MealPlanID INT IDENTITY(1,1) PRIMARY KEY,
    UserID VARCHAR(10) NOT NULL FOREIGN KEY REFERENCES Users(UserID),
    PlanName NVARCHAR(150) NOT NULL,
    DateCreated DATETIME NOT NULL DEFAULT GETDATE()
);

CREATE TABLE MealPlanItems (
    MealPlanItemID INT IDENTITY(1,1) PRIMARY KEY,
    MealPlanID INT NOT NULL FOREIGN KEY REFERENCES MealPlans(MealPlanID),
    FoodItemID INT NOT NULL FOREIGN KEY REFERENCES FoodItems(FoodItemID),
    Servings DECIMAL(8,2) NOT NULL CHECK (Servings > 0),
    -- Per-serving nutrition copied from FoodItems when the plan is saved (keeps saved totals fixed).
    Calories DECIMAL(10,2) NOT NULL,
    ProteinGrams DECIMAL(10,2) NOT NULL,
    CarbsGrams DECIMAL(10,2) NOT NULL,
    FatGrams DECIMAL(10,2) NOT NULL,
    CONSTRAINT CK_MealPlanItems_NonNegative CHECK (Calories >= 0 AND ProteinGrams >= 0 AND CarbsGrams >= 0 AND FatGrams >= 0),
    CONSTRAINT UQ_MealPlanItems_PlanFood UNIQUE (MealPlanID, FoodItemID)
);
GO

-- For local testing, run SeedTestAccounts.sql after creating these tables.
-- It adds one admin and one student using salted password hashes.
