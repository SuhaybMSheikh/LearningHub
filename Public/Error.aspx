<%@ Page Title="Something went wrong" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Error.aspx.cs" Inherits="LearningHub.Public.Error" %>
<asp:Content ID="BodyError" ContentPlaceHolderID="MainContent" runat="server">
    <!-- Friendly page shown instead of the ASP.NET error screen (see customErrors in Web.config). -->
    <section class="public-detail">
        <div class="public-detail-card">
            <p class="public-eyebrow">Sorry about that</p>
            <h1>Something went wrong</h1>
            <asp:PlaceHolder ID="phHtml" runat="server" Visible="false">
                <p>Your text included characters such as <strong>&lt;</strong> or <strong>&gt;</strong> that are not allowed, so it was not saved.
                   Please go back, remove those characters and try again.</p>
            </asp:PlaceHolder>
            <asp:PlaceHolder ID="phGeneral" runat="server">
                <p>We could not complete your request. Please go back and try again. If the problem continues, contact the administrator.</p>
            </asp:PlaceHolder>
            <div class="public-actions">
                <a class="public-button" href="javascript:history.back()">&larr; Go back</a>
                <asp:HyperLink runat="server" CssClass="public-button public-button-secondary" NavigateUrl="~/Public/Default.aspx">Home page</asp:HyperLink>
            </div>
        </div>
    </section>
</asp:Content>
