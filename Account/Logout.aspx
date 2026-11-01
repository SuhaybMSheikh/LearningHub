<%@ Page Title="Logout" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Logout.aspx.cs" Inherits="LearningHub.Account.Logout" %>

<asp:Content ID="HeadLogout" ContentPlaceHolderID="HeadContent" runat="server">
</asp:Content>

<asp:Content ID="BodyLogout" ContentPlaceHolderID="MainContent" runat="server">
    <!-- Owner: Member B -->
    <!-- Purpose: Asks for confirmation; only the button (a POST) calls AuthHelper.LogOut.
         Simply opening this URL does not sign anyone out, so other websites cannot log users out. -->
    <section class="app-page">
        <h1>Sign out</h1>
        <asp:Panel ID="pnlContent" runat="server">
            <p>Do you want to sign out of LearningHub?</p>
            <p><asp:Button ID="btnLogout" runat="server" Text="Sign out" CausesValidation="false" OnClick="btnLogout_Click" /></p>
        </asp:Panel>
    </section>
</asp:Content>
