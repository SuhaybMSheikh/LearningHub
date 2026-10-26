<%@ Page Title="My Enrollments" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="MyEnrollments.aspx.cs" Inherits="LearningHub.Account.MyEnrollments" %>
<asp:Content ID="BodyMyEnrollments" ContentPlaceHolderID="MainContent" runat="server">
    <p><asp:HyperLink runat="server" NavigateUrl="~/Students/Dashboard.aspx#lessons">View my lessons and progress</asp:HyperLink></p>
</asp:Content>