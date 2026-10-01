<%@ Page Title="About" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="About.aspx.cs" Inherits="LearningHub.Public.About" %>
<asp:Content ID="HeadAbout" ContentPlaceHolderID="HeadContent" runat="server">
    <link rel="stylesheet" type="text/css" href='<%= ResolveUrl("~/Content/Public.css?v=2") %>' />
</asp:Content>
<asp:Content ID="BodyAbout" ContentPlaceHolderID="MainContent" runat="server">
    <a class="public-skip" href="#about-title">Skip to page content</a>
    <section class="public-page-heading" aria-labelledby="about-title">
        <p class="public-eyebrow">The idea behind LearningHub</p>
        <h1 id="about-title">Everyday learning.<br />More confident choices.</h1>
        <p>A student-built introduction to nutrition and meal planning.</p>
    </section>
    <!-- Editable project information; retain the team's mission and objectives. -->
    <div class="public-about-grid">
        <section class="public-about-panel" aria-labelledby="mission-title">
            <p class="public-eyebrow">01 &middot; Our purpose</p><h2 id="mission-title">Our mission</h2>
            <p>LearningHub helps students find clear lessons about food and everyday wellbeing in one place. It is a university group project designed to make learning practical and easy to revisit.</p>
        </section>
        <section class="public-about-panel" aria-labelledby="objectives-title">
            <p class="public-eyebrow">02 &middot; What we aim to do</p><h2 id="objectives-title">Our objectives</h2>
            <ul>
                <li>Let visitors browse lesson previews by topic.</li>
                <li>Let registered students read full lessons, mark them complete, and check their understanding with short quizzes.</li>
                <li>Help students discuss lessons, build meal plans, and revisit their progress.</li>
            </ul>
        </section>
        <section class="public-about-panel" aria-labelledby="audience-title">
            <p class="public-eyebrow">03 &middot; Who it is for</p><h2 id="audience-title">Target audience</h2>
            <p>Students and beginners who want a clear starting point for learning about food and planning everyday meals. Visitors can explore previews before creating a student account.</p>
        </section>
        <section class="public-about-panel" aria-labelledby="scope-title">
            <p class="public-eyebrow">04 &middot; Learn, practise, reflect</p><h2 id="scope-title">Project scope</h2>
            <p>Browse lessons, check your understanding with quizzes, discuss ideas, and put your learning into practice with the Meal Builder. Your student dashboard brings your saved plans and progress together.</p>
        </section>
    </div>
    <div class="public-actions public-section">
        <asp:HyperLink runat="server" CssClass="public-button" NavigateUrl="~/Public/Browse.aspx">Browse lessons &rarr;</asp:HyperLink>
    </div>
</asp:Content>
