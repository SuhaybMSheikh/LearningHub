<%@ Page Title="Student dashboard" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Dashboard.aspx.cs" Inherits="LearningHub.Students.Dashboard" %>
<asp:Content ID="HeadDashboard" ContentPlaceHolderID="HeadContent" runat="server">
    <link href="../Content/Account.css" rel="stylesheet" />
</asp:Content>
<asp:Content ID="BodyDashboard" ContentPlaceHolderID="MainContent" runat="server">
    <section class="dashboard-shell">
        <div class="dashboard-heading">
            <span class="eyebrow">STUDENT DASHBOARD</span>
            <h1>Welcome, <%: LearningHub.AuthHelper.GetCurrentUserName(Session) %>.</h1>
            <p>Your space to explore, practise and connect. What would you like to learn today?</p>
        </div>
        <div class="dashboard-grid">
            <asp:HyperLink runat="server" NavigateUrl="~/Public/Browse.aspx" CssClass="dashboard-card"><span class="card-number">01</span><h2>Browse resources &rarr;</h2><p>Discover something new and continue learning.</p></asp:HyperLink>
            <asp:HyperLink runat="server" NavigateUrl="~/Students/Assessment.aspx" CssClass="dashboard-card"><span class="card-number">02</span><h2>Assessments &rarr;</h2><p>Put what you have learned into practice.</p></asp:HyperLink>
            <asp:HyperLink runat="server" NavigateUrl="~/Students/Discussion.aspx" CssClass="dashboard-card"><span class="card-number">03</span><h2>Discussions &rarr;</h2><p>Ask questions and exchange ideas.</p></asp:HyperLink>
        </div>
    </section>
</asp:Content>
