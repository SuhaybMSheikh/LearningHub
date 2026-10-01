<%@ Page Title="Admin dashboard" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Dashboard.aspx.cs" Inherits="LearningHub.Admin.Dashboard" %>
<asp:Content ID="HeadDashboard" ContentPlaceHolderID="HeadContent" runat="server">
    <link href="../Content/Account.css" rel="stylesheet" />
</asp:Content>
<asp:Content ID="BodyDashboard" ContentPlaceHolderID="MainContent" runat="server">
    <section class="dashboard-shell">
        <div class="dashboard-heading">
            <span class="eyebrow">ADMIN DASHBOARD</span>
            <h1>Welcome, <%: LearningHub.AuthHelper.GetCurrentUserName(Session) %>.</h1>
            <p>Your space to manage LearningHub. Choose an area below to get started.</p>
        </div>
        <div class="dashboard-grid">
            <asp:HyperLink runat="server" NavigateUrl="~/Admin/ManageResources.aspx" CssClass="dashboard-card"><span class="card-number">01</span><h2>Manage resources &rarr;</h2><p>Organize the learning materials available to students.</p></asp:HyperLink>
            <asp:HyperLink runat="server" NavigateUrl="~/Admin/ManageUsers.aspx" CssClass="dashboard-card"><span class="card-number">02</span><h2>Manage users &rarr;</h2><p>Review student accounts and your community.</p></asp:HyperLink>
            <asp:HyperLink runat="server" NavigateUrl="~/Admin/ManageDiscussions.aspx" CssClass="dashboard-card"><span class="card-number">03</span><h2>Manage discussions &rarr;</h2><p>Keep conversations helpful and welcoming.</p></asp:HyperLink>
            <asp:HyperLink runat="server" NavigateUrl="~/Admin/ManageFood.aspx" CssClass="dashboard-card"><span class="card-number">04</span><h2>Manage food &rarr;</h2><p>Food tools will be added in a later phase.</p></asp:HyperLink>
            <asp:HyperLink runat="server" NavigateUrl="~/Admin/ManageQuizzes.aspx" CssClass="dashboard-card"><span class="card-number">05</span><h2>Manage quizzes &rarr;</h2><p>Add and edit true/false questions for lessons.</p></asp:HyperLink>
        </div>
    </section>
</asp:Content>
