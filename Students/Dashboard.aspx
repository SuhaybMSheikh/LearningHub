<%@ Page Title="Student Dashboard" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Dashboard.aspx.cs" Inherits="LearningHub.Students.Dashboard" %>

<asp:Content ID="DashboardContent" ContentPlaceHolderID="MainContent" runat="server">
    <h2>Student Dashboard</h2>
    <p><asp:Label ID="lblWelcome" runat="server" /></p>

    <nav aria-label="Student pages">
        <ul>
            <li><a href="Dashboard.aspx">Dashboard</a></li>
            <li><asp:HyperLink ID="hlBrowseLessons" runat="server" NavigateUrl="~/Public/Browse.aspx">Browse Lessons</asp:HyperLink></li>
            <li><a href="LessonViewer.aspx">Lesson Viewer</a></li>
            <li><a href="Quiz.aspx">Quiz</a></li>
            <li><a href="QuizResult.aspx">Quiz Result</a></li>
            <li><a href="MealBuilder.aspx">Meal Builder</a></li>
            <li><a href="MyMealPlans.aspx">My Meal Plans</a></li>
            <li><a href="MealPlanDetail.aspx">Meal Plan Detail</a></li>
        </ul>
    </nav>
</asp:Content>
