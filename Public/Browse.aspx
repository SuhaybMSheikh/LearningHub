<%@ Page Title="Browse Lessons" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Browse.aspx.cs" Inherits="LearningHub.Public.Browse" %>
<asp:Content ID="HeadBrowse" ContentPlaceHolderID="HeadContent" runat="server">
    <link rel="stylesheet" type="text/css" href='<%= ResolveUrl("~/Content/Public.css?v=2") %>' />
    <!-- Small internal CSS example required by the project roadmap. -->
    <style>.public-page .public-results-count { font-weight: 600; }</style>
</asp:Content>
<asp:Content ID="BodyBrowse" ContentPlaceHolderID="MainContent" runat="server">
    <a class="public-skip" href="#browse-title">Skip to page content</a>
    <section class="public-page-heading" aria-labelledby="browse-title">
        <p class="public-eyebrow">Your next small step</p>
        <h1 id="browse-title">Browse lessons</h1>
        <p>Explore nutrition, meal planning, and practical food skills at your own pace. Students can sign in to read full lessons, take quizzes, and join discussions.</p>
    </section>
    <!-- Existing Web Forms postback controls; the shared server form stays in Site.Master. -->
    <asp:Panel runat="server" CssClass="public-filters" DefaultButton="btnSearch" role="search">
        <div class="public-field public-search-field">
            <asp:Label runat="server" AssociatedControlID="txtSearch" Text="Search lessons" />
            <asp:TextBox ID="txtSearch" runat="server" MaxLength="100" placeholder="Search by title or category" />
        </div>
        <div class="public-field">
            <asp:Label runat="server" AssociatedControlID="ddlCategory" Text="Category" />
            <asp:DropDownList ID="ddlCategory" runat="server" />
        </div>
        <asp:Button ID="btnSearch" runat="server" CssClass="public-button" Text="Find lessons" OnClick="btnSearch_Click" />
        <asp:HyperLink runat="server" CssClass="public-clear" NavigateUrl="~/Public/Browse.aspx">Clear filters</asp:HyperLink>
    </asp:Panel>
    <section class="public-section" aria-labelledby="results-title">
        <div class="public-section-heading"><h2 id="results-title">Lesson previews</h2>
            <asp:Label ID="lblMessage" runat="server" CssClass="public-results-count" role="status" />
        </div>
        <asp:Panel ID="pnlEmpty" runat="server" CssClass="public-notice" Visible="false">
            <h3>No lessons match your search.</h3>
            <p>Try another keyword or category, or clear your filters to see all available lessons.</p>
            <asp:HyperLink runat="server" NavigateUrl="~/Public/Browse.aspx">Clear filters</asp:HyperLink>
        </asp:Panel>
        <!-- The same database results now render as cards instead of table rows. -->
        <div class="public-lesson-grid">
            <asp:Repeater ID="gvResources" runat="server">
                <ItemTemplate>
                    <article class="public-lesson-card">
                        <img class="public-lesson-image" src='<%# ResolveUrl("~/Content/Images/" + new[] { "nutrition.svg", "planning.svg", "shopping.svg" }[Container.ItemIndex % 3]) %>' alt="" width="600" height="360" loading="lazy" />
                        <div class="public-card-body">
                            <p class="public-category"><%#: Eval("CategoryName") %></p>
                            <h3><%#: Eval("Title") %></h3>
                            <p><%#: Eval("Preview") %></p>
                            <div class="public-card-action">
                                <asp:HyperLink runat="server" NavigateUrl='<%# "~/Public/ResourceDetail.aspx?ResourceID=" + Eval("ResourceID") %>'>View lesson preview &rarr;</asp:HyperLink>
                                <asp:PlaceHolder runat="server" Visible='<%# !LearningHub.AuthHelper.IsLoggedIn(Session) %>'>
                                    <p class="public-guest-note">Sign in to read the full lesson.</p>
                                </asp:PlaceHolder>
                            </div>
                        </div>
                    </article>
                </ItemTemplate>
            </asp:Repeater>
        </div>
    </section>
</asp:Content>
