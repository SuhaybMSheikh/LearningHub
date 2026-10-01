<%@ Page Title="Home" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Default.aspx.cs" Inherits="LearningHub.Public.Default" %>

<asp:Content ID="HeadDefault" ContentPlaceHolderID="HeadContent" runat="server">
</asp:Content>

<asp:Content ID="BodyDefault" ContentPlaceHolderID="MainContent" runat="server">
    <section>
        <h1>Welcome to LearningHub</h1>
        <p>Browse food and wellbeing lessons, try short quizzes, discuss lessons, and build meal plans.</p>
        <p>Visitors can preview lessons. Students can sign in to use the learning tools.</p>
        <p><asp:HyperLink runat="server" NavigateUrl="~/Public/Browse.aspx">Browse lessons</asp:HyperLink></p>
        <asp:Panel ID="pnlGuest" runat="server">
            <p><asp:HyperLink runat="server" NavigateUrl="~/Account/Register.aspx">Create an account</asp:HyperLink> &middot;
               <asp:HyperLink runat="server" NavigateUrl="~/Account/Login.aspx">Sign in</asp:HyperLink></p>
        </asp:Panel>
        <asp:Panel ID="pnlSignedIn" runat="server">
            <p><asp:HyperLink ID="hlDashboard" runat="server">Go to your dashboard</asp:HyperLink></p>
        </asp:Panel>
    </section>
    <section>
        <h2>Try the Meal Builder</h2>
        <p>Choose foods, adjust servings, and see the plate's nutrition totals before saving a plan.</p>
        <asp:Panel ID="pnlMealGuest" runat="server">
            <p><asp:HyperLink runat="server" NavigateUrl="~/Account/Register.aspx">Create a student account to try it</asp:HyperLink>.</p>
        </asp:Panel>
        <asp:Panel ID="pnlMealStudent" runat="server">
            <p><asp:HyperLink runat="server" NavigateUrl="~/Students/MealBuilder.aspx">Open the Meal Builder</asp:HyperLink>.</p>
        </asp:Panel>
    </section>
</asp:Content>