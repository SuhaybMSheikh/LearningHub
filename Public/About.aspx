<%@ Page Title="About" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="About.aspx.cs" Inherits="LearningHub.Public.About" %>

<asp:Content ID="BodyAbout" ContentPlaceHolderID="MainContent" runat="server">
    <section>
        <h1>About LearningHub</h1>
        <h2>Our mission</h2>
        <p>LearningHub helps students find clear lessons about food and everyday wellbeing in one place. It is a university group project designed to make learning practical and easy to revisit.</p>
        <h2>Our objectives</h2>
        <ul>
            <li>Let visitors browse lesson previews by topic.</li>
            <li>Let registered students read full lessons, mark them complete, and check their understanding with short quizzes.</li>
            <li>Help students discuss lessons, build meal plans, and revisit their progress.</li>
        </ul>
        <p><asp:HyperLink runat="server" NavigateUrl="~/Public/Browse.aspx">Explore the lessons</asp:HyperLink></p>
    </section>
</asp:Content>