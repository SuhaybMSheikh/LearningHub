<%@ Page Title="Student dashboard" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Dashboard.aspx.cs" Inherits="LearningHub.Students.Dashboard" %>
<asp:Content ID="HeadDashboard" ContentPlaceHolderID="HeadContent" runat="server">
    <link href="../Content/Account.css" rel="stylesheet" />
</asp:Content>
<asp:Content ID="BodyDashboard" ContentPlaceHolderID="MainContent" runat="server">
    <section class="dashboard-shell">
        <div class="dashboard-heading">
            <span class="public-eyebrow">STUDENT DASHBOARD</span>
            <h1>Welcome, <%: LearningHub.AuthHelper.GetCurrentUserName(Session) %>.</h1>
            <p>Your progress so far, followed by the places to continue learning.</p>
        </div>
        <ul>
            <li>Lessons completed: <strong><asp:Label ID="lblCompleted" runat="server" /></strong></li>
            <li>Quizzes taken: <strong><asp:Label ID="lblQuizzes" runat="server" /></strong></li>
            <li>Average quiz score: <strong><asp:Label ID="lblAverage" runat="server" /></strong></li>
            <li>Saved meal plans: <strong><asp:Label ID="lblPlans" runat="server" /></strong></li>
        </ul>
        <h2>Recent meal plans</h2>
        <asp:GridView ID="gvRecentPlans" runat="server" AutoGenerateColumns="false" EmptyDataText="No meal plans saved yet.">
            <Columns>
                <asp:BoundField DataField="PlanName" HeaderText="Plan" HtmlEncode="true" />
                <asp:BoundField DataField="DateCreated" HeaderText="Saved" DataFormatString="{0:yyyy-MM-dd}" HtmlEncode="false" />
                <asp:HyperLinkField Text="View" DataNavigateUrlFields="MealPlanID"
                    DataNavigateUrlFormatString="~/Students/MealPlanDetail.aspx?MealPlanID={0}" />
            </Columns>
        </asp:GridView>
        <div class="dashboard-grid">
            <asp:HyperLink runat="server" NavigateUrl="~/Public/Browse.aspx" CssClass="dashboard-card"><span class="card-number">01</span><h2>Browse lessons &rarr;</h2><p>Discover something new and continue learning.</p></asp:HyperLink>
            <asp:HyperLink runat="server" NavigateUrl="~/Students/Quiz.aspx" CssClass="dashboard-card"><span class="card-number">02</span><h2>Quizzes &rarr;</h2><p>Put what you have learned into practice.</p></asp:HyperLink>
            <asp:HyperLink runat="server" NavigateUrl="~/Students/Discussion.aspx" CssClass="dashboard-card"><span class="card-number">03</span><h2>Discussions &rarr;</h2><p>Ask questions and exchange ideas.</p></asp:HyperLink>
            <asp:HyperLink runat="server" NavigateUrl="~/Students/MealBuilder.aspx" CssClass="dashboard-card"><span class="card-number">04</span><h2>Meal Builder &rarr;</h2><p>Build a plate and save your nutrition plan.</p></asp:HyperLink>
        </div>
        <div class="dashboard-more">
            <h2>More student pages</h2>
            <p><a href="LessonViewer.aspx">Lesson Viewer</a> &middot;
               <a href="QuizResult.aspx">My Quiz Results</a> &middot;
               <a href="MyMealPlans.aspx">My Meal Plans</a> &middot;
               <a href="../Account/MyProgress.aspx">My Progress</a></p>
        </div>
    </section>
</asp:Content>
