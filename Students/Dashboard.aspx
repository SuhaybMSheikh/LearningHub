<%@ Page Title="Student Dashboard" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Dashboard.aspx.cs" Inherits="LearningHub.Students.Dashboard" %>

<asp:Content ID="DashboardContent" ContentPlaceHolderID="MainContent" runat="server">
    <h2>Student Dashboard</h2>
    <p>Welcome to the student area. These pages will be completed in later phases.</p>

    <nav aria-label="Student pages">
        <ul>
            <li><a href="Dashboard.aspx">Dashboard</a></li>
            <li><a href="LessonViewer.aspx">Lesson Viewer</a></li>
            <li><a href="Quiz.aspx">Quiz</a></li>
            <li><a href="QuizResult.aspx">Quiz Result</a></li>
            <li><a href="MealBuilder.aspx">Meal Builder</a></li>
            <li><a href="MyMealPlans.aspx">My Meal Plans</a></li>
            <li><a href="MealPlanDetail.aspx">Meal Plan Detail</a></li>
        </ul>
    </nav>
</asp:Content>
