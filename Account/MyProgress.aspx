<%@ Page Title="My Progress" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="MyProgress.aspx.cs" Inherits="LearningHub.Account.MyProgress" %>

<asp:Content ID="BodyMyProgress" ContentPlaceHolderID="MainContent" runat="server">
    <section>
        <h1>My Progress</h1>
        <p>Lessons completed: <strong><asp:Label ID="lblCompleted" runat="server" /></strong> &middot;
           Quizzes taken: <strong><asp:Label ID="lblQuizzes" runat="server" /></strong> &middot;
           Average score: <strong><asp:Label ID="lblAverage" runat="server" /></strong> &middot;
           Saved meal plans: <strong><asp:Label ID="lblPlans" runat="server" /></strong></p>
        <h2 id="lessons">My lessons</h2>
        <asp:GridView ID="gvEnrollments" runat="server" AutoGenerateColumns="false" EmptyDataText="No lessons marked complete yet.">
            <Columns>
                <asp:BoundField DataField="Title" HeaderText="Lesson" HtmlEncode="true" />
                <asp:BoundField DataField="ProgressStatus" HeaderText="Progress" HtmlEncode="true" />
                <asp:HyperLinkField Text="Read" DataNavigateUrlFields="ResourceID"
                    DataNavigateUrlFormatString="~/Students/LessonViewer.aspx?LessonID={0}" />
            </Columns>
        </asp:GridView>
        <h2>Recent quizzes</h2>
        <asp:GridView ID="gvQuizzes" runat="server" AutoGenerateColumns="false" EmptyDataText="No quizzes taken yet.">
            <Columns>
                <asp:BoundField DataField="Title" HeaderText="Quiz" HtmlEncode="true" />
                <asp:BoundField DataField="Score" HeaderText="Score (%)" />
                <asp:HyperLinkField Text="Result" DataNavigateUrlFields="SubmissionID"
                    DataNavigateUrlFormatString="~/Students/QuizResult.aspx?SubmissionID={0}" />
            </Columns>
        </asp:GridView>
        <h2>Recent meal plans</h2>
        <asp:GridView ID="gvPlans" runat="server" AutoGenerateColumns="false" EmptyDataText="No meal plans saved yet.">
            <Columns>
                <asp:BoundField DataField="PlanName" HeaderText="Plan" HtmlEncode="true" />
                <asp:HyperLinkField Text="View" DataNavigateUrlFields="MealPlanID"
                    DataNavigateUrlFormatString="~/Students/MealPlanDetail.aspx?MealPlanID={0}" />
            </Columns>
        </asp:GridView>
    </section>
</asp:Content>