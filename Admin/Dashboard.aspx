<%@ Page Title="Admin Dashboard" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Dashboard.aspx.cs" Inherits="LearningHub.Admin.Dashboard" %>

<asp:Content ID="HeadDashboard" ContentPlaceHolderID="HeadContent" runat="server">
</asp:Content>

<asp:Content ID="BodyDashboard" ContentPlaceHolderID="MainContent" runat="server">
    <!-- Owner: Member D -->
    <!-- Purpose: Summary stats (user count, submissions, posts) pulled live from the DB. Requires Role == Admin. -->

    <h2>Admin Dashboard</h2>

    <asp:Panel ID="pnlContent" runat="server">
        <p><em>TODO (Member D): build this page's UI here.</em></p>
    </asp:Panel>

</asp:Content>
