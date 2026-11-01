<%@ Page Title="Page not found" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="NotFound.aspx.cs" Inherits="LearningHub.Public.NotFound" %>
<asp:Content ID="BodyNotFound" ContentPlaceHolderID="MainContent" runat="server">
    <!-- Friendly 404 page (see customErrors and httpErrors in Web.config). -->
    <section class="public-detail">
        <div class="public-detail-card">
            <p class="public-eyebrow">Error 404</p>
            <h1>Page not found</h1>
            <p>The page you asked for does not exist or has moved.</p>
            <div class="public-actions">
                <asp:HyperLink runat="server" CssClass="public-button" NavigateUrl="~/Public/Default.aspx">Home page</asp:HyperLink>
                <asp:HyperLink runat="server" CssClass="public-button public-button-secondary" NavigateUrl="~/Public/Browse.aspx">Browse lessons</asp:HyperLink>
            </div>
        </div>
    </section>
</asp:Content>
