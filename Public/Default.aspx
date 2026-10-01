<%@ Page Title="Home" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Default.aspx.cs" Inherits="LearningHub.Public.Default" %>
<asp:Content ID="HeadDefault" ContentPlaceHolderID="HeadContent" runat="server">
    <link rel="stylesheet" type="text/css" href='<%= ResolveUrl("~/Content/Public.css?v=2") %>' />
</asp:Content>
<asp:Content ID="BodyDefault" ContentPlaceHolderID="MainContent" runat="server">
    <a class="public-skip" href="#home-title">Skip to page content</a>
    <!-- Introduction; existing shared account and dashboard routes. -->
    <section class="public-hero" aria-labelledby="home-title">
        <div>
            <p class="public-eyebrow">Learn a little. Plan a little. Eat well.</p>
            <h1 id="home-title">Good food habits<br />start with curiosity.</h1>
            <p class="public-lead">Make sense of nutrition and bring more confidence to your kitchen. Explore simple lessons on balanced meals, thoughtful shopping, and planning your week.</p>
            <div class="public-actions">
                <asp:HyperLink runat="server" CssClass="public-button" NavigateUrl="~/Public/Browse.aspx">Browse lessons &rarr;</asp:HyperLink>
                <asp:HyperLink runat="server" CssClass="public-button public-button-secondary" NavigateUrl="~/Public/About.aspx">Our learning mission</asp:HyperLink>
            </div>
            <asp:Panel ID="pnlGuest" runat="server" CssClass="public-account-prompt">
                <asp:HyperLink runat="server" NavigateUrl="~/Account/Register.aspx">Create an account</asp:HyperLink> to start learning, or
                <asp:HyperLink runat="server" NavigateUrl="~/Account/Login.aspx">sign in</asp:HyperLink>.
            </asp:Panel>
            <asp:Panel ID="pnlSignedIn" runat="server" CssClass="public-account-prompt">
                <asp:HyperLink ID="hlDashboard" runat="server">Go to your dashboard &rarr;</asp:HyperLink>
            </asp:Panel>
        </div>
        <div class="public-hero-art">
            <img src="<%= ResolveUrl("~/Content/Images/nutrition.svg") %>" alt="Illustrated plate with vegetables, grains, and protein" width="600" height="360" />
            <p>One meal. One small step.</p>
        </div>
    </section>
    <section class="public-intro" aria-labelledby="intro-title">
        <p class="public-eyebrow">Food knowledge for everyday life</p>
        <h2 id="intro-title">Build your understanding, one lesson at a time.</h2>
        <p>Start with the basics, explore practical ideas, and discover an approach to meal planning that fits your routine. Find your starting point in the lesson previews below.</p>
    </section>
    <!-- Live summaries from the team's existing LearningResources table. -->
    <section class="public-section" aria-labelledby="featured-title">
        <p class="public-eyebrow">A place to begin</p>
        <h2 id="featured-title">Featured lessons</h2>
        <asp:Panel ID="pnlFeaturedMessage" runat="server" Visible="false" CssClass="public-notice" role="status">
            <asp:Literal ID="litFeaturedMessage" runat="server" Mode="Encode" />
        </asp:Panel>
        <div class="public-lesson-grid">
            <asp:Repeater ID="rptFeatured" runat="server">
                <ItemTemplate>
                    <article class="public-lesson-card">
                        <img class="public-lesson-image" src='<%# ResolveUrl("~/Content/Images/" + new[] { "nutrition.svg", "planning.svg", "shopping.svg" }[Container.ItemIndex % 3]) %>' alt="" width="600" height="360" />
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
    <!-- Keep the existing role-aware Meal Builder entry points. -->
    <section class="public-meal-teaser" aria-labelledby="meal-title">
        <div><p class="public-eyebrow">Put your learning into practice</p><h2 id="meal-title">Try the Meal Builder</h2>
        <p>Choose foods, adjust servings, and see your plate's nutrition totals before saving a plan.</p></div>
        <asp:Panel ID="pnlMealGuest" runat="server">
            <asp:HyperLink runat="server" CssClass="public-button" NavigateUrl="~/Account/Register.aspx">Create a student account &rarr;</asp:HyperLink>
        </asp:Panel>
        <asp:Panel ID="pnlMealStudent" runat="server">
            <asp:HyperLink runat="server" CssClass="public-button" NavigateUrl="~/Students/MealBuilder.aspx">Open the Meal Builder &rarr;</asp:HyperLink>
        </asp:Panel>
    </section>
</asp:Content>
