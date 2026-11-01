<%@ Page Title="Admin dashboard" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Dashboard.aspx.cs" Inherits="LearningHub.Admin.Dashboard" %>
<asp:Content ID="HeadDashboard" ContentPlaceHolderID="HeadContent" runat="server">
    <link href="../Content/Admin.css?v=2" rel="stylesheet" />
</asp:Content>
<asp:Content ID="BodyDashboard" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page admin-workspace">
        <div class="admin-hero">
            <div><span class="public-eyebrow">ADMIN DASHBOARD</span>
            <h1>Welcome, <%: LearningHub.AuthHelper.GetCurrentUserName(Session) %>.</h1>
            <p>Keep your learning library and virtual kitchen ready for students.</p></div>
        </div>
        <div class="admin-section-heading"><div><h2>Manage your workspace</h2><p>Choose an area to get started.</p></div></div>
        <div class="admin-management-grid">
            <article class="admin-management-card"><span class="admin-card-icon" aria-hidden="true">&#128214;</span><h2>Lessons / Topics</h2><p>Create lessons, organize topics, and edit sections with images and videos.</p><a class="admin-manage-button" href="ManageResources.aspx">Manage Lessons / Topics <span aria-hidden="true">&rarr;</span></a></article>

            <article class="admin-management-card"><span class="admin-card-icon" aria-hidden="true">&#127807;</span><h2>Virtual Meal Builder</h2><p>Add or remove ingredients, organize food categories, and update nutrition values.</p><a class="admin-manage-button" href="ManageFood.aspx">Manage Virtual Meal Builder <span aria-hidden="true">&rarr;</span></a></article>
            <article class="admin-management-card"><span class="admin-card-icon" aria-hidden="true">&#128172;</span><h2>Discussions</h2><p>Review lesson conversations and moderate student posts and replies.</p><a class="admin-manage-button" href="ManageDiscussions.aspx">Manage Discussions <span aria-hidden="true">&rarr;</span></a></article>
            <article class="admin-management-card"><span class="admin-card-icon" aria-hidden="true">&#128101;</span><h2>Users</h2><p>Review registered accounts and manage access and user roles.</p><a class="admin-manage-button" href="ManageUsers.aspx">Manage Users <span aria-hidden="true">&rarr;</span></a></article>
            <article class="admin-management-card"><span class="admin-card-icon" aria-hidden="true">&#128193;</span><h2>Categories</h2><p>Add, rename or delete lesson and food categories.</p><a class="admin-manage-button" href="ManageCategories.aspx">Manage Categories <span aria-hidden="true">&rarr;</span></a></article>
        </div>
        <div class="admin-section-heading"><div><h2>Activity overview</h2><p>Current totals across LearningHub.</p></div></div>
        <asp:Label ID="lblMessage" runat="server" role="status" />
        <ul class="admin-stats">
            <li>Users: <strong><asp:Label ID="lblUsers" runat="server" /></strong></li>
            <li>Lessons: <strong><asp:Label ID="lblLessons" runat="server" /></strong></li>
            <li>Quizzes: <strong><asp:Label ID="lblQuizzes" runat="server" /></strong></li>
            <li>Ingredients: <strong><asp:Label ID="lblIngredients" runat="server" /></strong></li>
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



    </section>
</asp:Content>
