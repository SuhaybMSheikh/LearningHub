<%@ Page Title="Admin dashboard" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Dashboard.aspx.cs" Inherits="LearningHub.Admin.Dashboard" %>
<asp:Content ID="HeadDashboard" ContentPlaceHolderID="HeadContent" runat="server">
    <link href="../Content/Account.css" rel="stylesheet" />
</asp:Content>
<asp:Content ID="BodyDashboard" ContentPlaceHolderID="MainContent" runat="server">
    <section class="dashboard-shell">
        <div class="dashboard-heading">
            <span class="public-eyebrow">ADMIN DASHBOARD</span>
            <h1>Welcome, <%: LearningHub.AuthHelper.GetCurrentUserName(Session) %>.</h1>
            <p>Live activity across LearningHub.</p>
        </div>
        <ul>
            <li>Users: <strong><asp:Label ID="lblUsers" runat="server" /></strong></li>
            <li>Lessons: <strong><asp:Label ID="lblLessons" runat="server" /></strong></li>
            <li>Quiz submissions: <strong><asp:Label ID="lblSubmissions" runat="server" /></strong></li>
            <li>Meal plans: <strong><asp:Label ID="lblMealPlans" runat="server" /></strong></li>
            <li>Discussion posts: <strong><asp:Label ID="lblPosts" runat="server" /></strong></li>
        </ul>
        <h2>Most-used foods in saved plans</h2>
        <asp:GridView ID="gvPopularFoods" runat="server" AutoGenerateColumns="false" EmptyDataText="No foods have been used in saved plans yet.">
            <Columns>
                <asp:BoundField DataField="FoodName" HeaderText="Food" HtmlEncode="true" />
                <asp:BoundField DataField="PlansUsingFood" HeaderText="Plans" />
                <asp:BoundField DataField="TotalServings" HeaderText="Total servings" DataFormatString="{0:0.##}" />
            </Columns>
        </asp:GridView>
        <div class="dashboard-grid">
            <asp:HyperLink runat="server" NavigateUrl="~/Admin/ManageResources.aspx" CssClass="dashboard-card"><span class="card-number">01</span><h2>Manage resources &rarr;</h2><p>Organize the learning materials available to students.</p></asp:HyperLink>
            <asp:HyperLink runat="server" NavigateUrl="~/Admin/ManageUsers.aspx" CssClass="dashboard-card"><span class="card-number">02</span><h2>Manage users &rarr;</h2><p>Review student accounts and your community.</p></asp:HyperLink>
            <asp:HyperLink runat="server" NavigateUrl="~/Admin/ManageDiscussions.aspx" CssClass="dashboard-card"><span class="card-number">03</span><h2>Manage discussions &rarr;</h2><p>Keep conversations helpful and welcoming.</p></asp:HyperLink>
            <asp:HyperLink runat="server" NavigateUrl="~/Admin/ManageFood.aspx" CssClass="dashboard-card"><span class="card-number">04</span><h2>Manage food &rarr;</h2><p>Edit categories, foods and nutrition values.</p></asp:HyperLink>
            <asp:HyperLink runat="server" NavigateUrl="~/Admin/ManageQuizzes.aspx" CssClass="dashboard-card"><span class="card-number">05</span><h2>Manage quizzes &rarr;</h2><p>Add and edit true/false questions for lessons.</p></asp:HyperLink>
        </div>
    </section>
</asp:Content>
