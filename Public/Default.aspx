<%@ Page Title="Home" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Default.aspx.cs" Inherits="LearningHub.Public.Default" %>
<asp:Content ID="BodyDefault" ContentPlaceHolderID="MainContent" runat="server">
    <a class="public-skip" href="#home-title">Skip to page content</a>
    <!-- Introduction; existing shared account and dashboard routes. -->
    <section class="public-hero lh-hero" aria-labelledby="home-title">
        <div class="lh-hero-copy">
            <p class="public-eyebrow lh-enter">Learn a little. Plan a little. Eat well.</p>
            <h1 id="home-title" class="lh-hero-title">
                <span class="lh-line"><span>Good food habits</span></span>
                <span class="lh-line"><span>start with <em>curiosity.</em></span></span>
            </h1>
            <p class="public-lead lh-enter">Make sense of nutrition and bring more confidence to your kitchen. Explore simple lessons on balanced meals, thoughtful shopping, and planning your week.</p>
            <div class="public-actions lh-enter">
                <asp:HyperLink runat="server" CssClass="public-button" NavigateUrl="~/Public/Browse.aspx">Browse lessons &rarr;</asp:HyperLink>
                <asp:HyperLink runat="server" CssClass="public-button public-button-secondary" NavigateUrl="~/Public/About.aspx">Our learning mission</asp:HyperLink>
            </div>
            <asp:Panel ID="pnlGuest" runat="server" CssClass="public-account-prompt lh-enter">
                <asp:HyperLink runat="server" NavigateUrl="~/Account/Register.aspx">Create an account</asp:HyperLink> to start learning, or
                <asp:HyperLink runat="server" NavigateUrl="~/Account/Login.aspx">sign in</asp:HyperLink>.
            </asp:Panel>
            <asp:Panel ID="pnlSignedIn" runat="server" CssClass="public-account-prompt lh-enter">
                <asp:HyperLink ID="hlDashboard" runat="server">Go to your dashboard &rarr;</asp:HyperLink>
            </asp:Panel>
        </div>

        <!-- Visual only: the bowl and ingredients move at different speeds while scrolling (Scripts/ui-effects.js). -->
        <div class="lh-hero-visual">
            <div class="lh-hero-disc" data-speed="-0.08"></div>
            <div class="lh-hero-bowl-wrap" data-speed="0.12" data-rotate="0.025">
                <img class="lh-hero-bowl" src="<%= ResolveUrl("~/Content/Images/hero-bowl.webp") %>" alt="A colourful bowl of salad with chicken, egg, avocado, quinoa and vegetables" width="900" height="681" fetchpriority="high" />
            </div>
            <span class="lh-float lh-float-1" data-speed="0.45"><img src="<%= ResolveUrl("~/Content/Images/MealBuilder/avocado.svg") %>" alt="" /></span>
            <span class="lh-float lh-float-2" data-speed="0.3"><img src="<%= ResolveUrl("~/Content/Images/MealBuilder/tomato.svg") %>" alt="" /></span>
            <span class="lh-float lh-float-3" data-speed="0.6"><img src="<%= ResolveUrl("~/Content/Images/MealBuilder/egg.svg") %>" alt="" /></span>
            <span class="lh-float lh-float-4" data-speed="0.22"><img src="<%= ResolveUrl("~/Content/Images/MealBuilder/broccoli.svg") %>" alt="" /></span>
            <span class="lh-float lh-float-5" data-speed="0.35"><img src="<%= ResolveUrl("~/Content/Images/MealBuilder/strawberries.svg") %>" alt="" /></span>
            <span class="lh-float lh-float-6" data-speed="0.55"><img src="<%= ResolveUrl("~/Content/Images/MealBuilder/carrots.svg") %>" alt="" /></span>
            <div class="lh-badge" aria-hidden="true">
                <svg viewBox="0 0 120 120">
                    <defs><path id="lh-badge-circle" d="M60,60 m-46,0 a46,46 0 1,1 92,0 a46,46 0 1,1 -92,0" /></defs>
                    <text><textPath href="#lh-badge-circle" textLength="286" lengthAdjust="spacing">LEARN &#8226; PLAN &#8226; COOK &#8226; EAT WELL &#8226;</textPath></text>
                </svg>
                <img src="<%= ResolveUrl("~/Content/Images/MealBuilder/apple.svg") %>" alt="" />
            </div>
        </div>
        <a class="lh-scroll-cue" href="#intro-title" aria-label="Scroll to the introduction"><span></span></a>
    </section>

    <!-- Decorative moving ribbon; it reacts to scroll direction and speed. -->
    <div class="lh-marquee" aria-hidden="true">
        <div class="lh-marquee-band lh-marquee-main">
            <div class="lh-marquee-track" data-marquee="1">
                <span>Balanced meals</span><img src="<%= ResolveUrl("~/Content/Images/MealBuilder/avocado.svg") %>" alt="" />
                <span>Smart shopping</span><img src="<%= ResolveUrl("~/Content/Images/MealBuilder/carrots.svg") %>" alt="" />
                <span>Weekly planning</span><img src="<%= ResolveUrl("~/Content/Images/MealBuilder/egg.svg") %>" alt="" />
                <span>Nutrition basics</span><img src="<%= ResolveUrl("~/Content/Images/MealBuilder/blueberries.svg") %>" alt="" />
                <span>Quick quizzes</span><img src="<%= ResolveUrl("~/Content/Images/MealBuilder/banana.svg") %>" alt="" />
            </div>
        </div>
        <div class="lh-marquee-band lh-marquee-back">
            <div class="lh-marquee-track" data-marquee="-1">
                <span>Learn</span><b>&#10022;</b><span>Plan</span><b>&#10022;</b><span>Cook</span><b>&#10022;</b><span>Eat well</span><b>&#10022;</b><span>Repeat</span><b>&#10022;</b>
            </div>
        </div>
    </div>

    <section class="public-intro lh-statement" aria-labelledby="intro-title">
        <p class="public-eyebrow">Food knowledge for everyday life</p>
        <h2 id="intro-title" class="lh-fill-text">Build your understanding, one lesson at a time. Small, practical steps add up to better everyday meals.</h2>
        <p>Start with the basics, explore practical ideas, and discover an approach to meal planning that fits your routine. Find your starting point in the lesson previews below.</p>
    </section>
    <!-- Live summaries from the team's existing LearningResources table. -->
    <section class="public-section" aria-labelledby="featured-title">
        <div class="lh-section-head">
            <div>
                <p class="public-eyebrow">A place to begin</p>
                <h2 id="featured-title">Featured lessons</h2>
            </div>
            <asp:HyperLink runat="server" CssClass="lh-link-arrow" NavigateUrl="~/Public/Browse.aspx">See all lessons <span aria-hidden="true">&rarr;</span></asp:HyperLink>
        </div>
        <asp:Panel ID="pnlFeaturedMessage" runat="server" Visible="false" CssClass="public-notice" role="status">
            <asp:Literal ID="litFeaturedMessage" runat="server" Mode="Encode" />
        </asp:Panel>
        <div class="public-lesson-grid">
            <asp:Repeater ID="rptFeatured" runat="server">
                <ItemTemplate>
                    <article class="public-lesson-card">
                        <div class="lh-card-media"><img class="public-lesson-image" src='<%# ResolveUrl("~/Content/Images/" + new[] { "nutrition.svg", "planning.svg", "shopping.svg" }[Container.ItemIndex % 3]) %>' alt="" width="600" height="360" /></div>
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
        <div class="lh-teaser-bowl" data-speed="-0.1" data-rotate="-0.02">
            <img src="<%= ResolveUrl("~/Content/Images/teaser-bowl.webp") %>" alt="" width="640" height="438" loading="lazy" />
        </div>
    </section>
    <p class="lh-art-credit">Ingredient artwork from <a href="https://github.com/jdecked/twemoji" target="_blank" rel="noopener">Twemoji</a>, licensed under CC BY 4.0.</p>
</asp:Content>
