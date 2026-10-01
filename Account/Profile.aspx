<%@ Page Title="My Profile" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Profile.aspx.cs" Inherits="LearningHub.Account.StudentProfile" %>

<asp:Content ID="HeadProfile" ContentPlaceHolderID="HeadContent" runat="server">
</asp:Content>

<asp:Content ID="BodyProfile" ContentPlaceHolderID="MainContent" runat="server">
    <!-- Owner: Member B -->
    <!-- Purpose: Shows/edits the logged-in user's own details. Requires login. -->

    <h2>My Profile</h2>

    <asp:Panel ID="pnlContent" runat="server">
        <p><em>TODO (Member B): build this page's UI here.</em></p>
    </asp:Panel>

</asp:Content>
