<%@ Page Title="Lesson Preview" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="ResourceDetail.aspx.cs" Inherits="LearningHub.Public.ResourceDetail" %>
<asp:Content ID="HeadResourceDetail" ContentPlaceHolderID="HeadContent" runat="server">
    <link rel="stylesheet" type="text/css" href='<%= ResolveUrl("~/Content/Public.css?v=2") %>' />
</asp:Content>
<asp:Content ID="BodyResourceDetail" ContentPlaceHolderID="MainContent" runat="server">
    <section class="public-detail">
        <p><asp:HyperLink runat="server" NavigateUrl="~/Public/Browse.aspx">&larr; Back to lessons</asp:HyperLink></p>
        <asp:Panel ID="pnlLesson" runat="server" Visible="false" CssClass="public-detail-card">
            <p class="public-eyebrow">A first look</p>
            <h1><asp:Literal ID="litTitle" runat="server" Mode="Encode" /></h1>
            <p class="public-category"><asp:Literal ID="litCategory" runat="server" Mode="Encode" /></p>
            <!-- Inline CSS example retained from the team's preview page. -->
            <p class="public-detail-copy" style="white-space: pre-wrap"><asp:Literal ID="litPreview" runat="server" Mode="Encode" /></p>
            <asp:Panel ID="pnlGuest" runat="server" Visible="false" CssClass="public-notice">
                <h2>Continue your learning</h2>
                <p>Want to read the full lesson, take its quiz, and join the discussion?</p>
                <div class="public-actions">
                    <asp:HyperLink runat="server" CssClass="public-button" NavigateUrl="~/Account/Register.aspx">Create an account</asp:HyperLink>
                    <asp:HyperLink runat="server" CssClass="public-button public-button-secondary" NavigateUrl="~/Account/Login.aspx">Sign in</asp:HyperLink>
                </div>
            </asp:Panel>
            <asp:Panel ID="pnlStudent" runat="server" Visible="false" CssClass="public-actions">
                <asp:HyperLink ID="hlReadLesson" runat="server" CssClass="public-button">Read the full lesson &rarr;</asp:HyperLink>
            </asp:Panel>
        </asp:Panel>
        <asp:Label ID="lblMessage" runat="server" CssClass="public-detail-message" role="status" />
    </section>
</asp:Content>
