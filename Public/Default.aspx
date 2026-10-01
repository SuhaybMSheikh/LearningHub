<%@ Page Title="Home" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Default.aspx.cs" Inherits="LearningHub.Public.Default" %>

<asp:Content ID="HeadDefault" ContentPlaceHolderID="HeadContent" runat="server">
</asp:Content>

<asp:Content ID="BodyDefault" ContentPlaceHolderID="MainContent" runat="server">
    <section>
        <h1>Welcome to LearningHub</h1>
        <p>Find learning resources, try short lesson quizzes and join student discussions.</p>
        <p>Browse what is available, then create an account to use the student pages.</p>
        <p><asp:HyperLink runat="server" NavigateUrl="~/Public/Browse.aspx">Browse resources</asp:HyperLink>
           or <asp:HyperLink runat="server" NavigateUrl="~/Account/Register.aspx">create an account</asp:HyperLink>.</p>
    </section>
</asp:Content>