-- =========================================================
-- LearningHub Database Schema
-- Owner: Member D (Admin & Content Management section)
-- Run this against your SQL Server / LocalDB instance to create the DB structure.
-- Rename table/column names to fit your group's chosen topic if needed.
-- =========================================================

CREATE TABLE Users (
    UserID          INT IDENTITY(1,1) PRIMARY KEY,
    FullName        NVARCHAR(100)   NOT NULL,
    Email           NVARCHAR(150)   NOT NULL UNIQUE,
    PasswordHash    NVARCHAR(256)   NOT NULL,
    Role            NVARCHAR(20)    NOT NULL DEFAULT 'Member', -- Member / Admin
    DateRegistered  DATETIME        NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Categories (
    CategoryID      INT IDENTITY(1,1) PRIMARY KEY,
    CategoryName    NVARCHAR(100)   NOT NULL
);

CREATE TABLE LearningResources (
    ResourceID      INT IDENTITY(1,1) PRIMARY KEY,
    Title           NVARCHAR(150)   NOT NULL,
    Description     NVARCHAR(MAX)   NULL,
    CategoryID      INT             NOT NULL FOREIGN KEY REFERENCES Categories(CategoryID),
    CreatedBy       INT             NOT NULL FOREIGN KEY REFERENCES Users(UserID),
    DateCreated     DATETIME        NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Enrollments (
    EnrollmentID    INT IDENTITY(1,1) PRIMARY KEY,
    UserID          INT             NOT NULL FOREIGN KEY REFERENCES Users(UserID),
    ResourceID      INT             NOT NULL FOREIGN KEY REFERENCES LearningResources(ResourceID),
    DateEnrolled    DATETIME        NOT NULL DEFAULT GETDATE(),
    ProgressStatus  NVARCHAR(30)    NOT NULL DEFAULT 'Not Started'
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
    UserID          INT             NOT NULL FOREIGN KEY REFERENCES Users(UserID),
    AssessmentID    INT             NOT NULL FOREIGN KEY REFERENCES Assessments(AssessmentID),
    Score           INT             NOT NULL DEFAULT 0,
    DateSubmitted   DATETIME        NOT NULL DEFAULT GETDATE()
);

CREATE TABLE DiscussionPosts (
    PostID          INT IDENTITY(1,1) PRIMARY KEY,
    UserID          INT             NOT NULL FOREIGN KEY REFERENCES Users(UserID),
    ResourceID      INT             NOT NULL FOREIGN KEY REFERENCES LearningResources(ResourceID),
    Content         NVARCHAR(MAX)   NOT NULL,
    DatePosted      DATETIME        NOT NULL DEFAULT GETDATE()
);

CREATE TABLE Comments (
    CommentID       INT IDENTITY(1,1) PRIMARY KEY,
    PostID          INT             NOT NULL FOREIGN KEY REFERENCES DiscussionPosts(PostID),
    UserID          INT             NOT NULL FOREIGN KEY REFERENCES Users(UserID),
    Content         NVARCHAR(MAX)   NOT NULL,
    DatePosted      DATETIME        NOT NULL DEFAULT GETDATE()
);
GO

-- Seed one admin account so Member D can log into the Admin section immediately.
-- NOTE: 'changeme' below is a PLAINTEXT placeholder only so you can see the row -
-- replace PasswordHash with a real hash produced by AuthHelper.HashPassword() before using it to log in.
INSERT INTO Users (FullName, Email, PasswordHash, Role)
VALUES ('System Admin', 'admin@learninghub.local', 'changeme', 'Admin');
GO
