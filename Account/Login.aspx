<%@ Page Title="Login" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Login.aspx.cs" Inherits="LearningHub.Account.Login" %>

<asp:Content ID="HeadLogin" ContentPlaceHolderID="HeadContent" runat="server">
</asp:Content>

<asp:Content ID="BodyLogin" ContentPlaceHolderID="MainContent" runat="server">
    <!-- Owner: Member B -->
    <h2>Login</h2>

    <asp:Label ID="lblEmail" runat="server" Text="Email" AssociatedControlID="txtEmail" /><br />
    <asp:TextBox ID="txtEmail" runat="server" TextMode="Email" /><br />
    <asp:RequiredFieldValidator ID="rfvEmail" runat="server" ControlToValidate="txtEmail"
        ErrorMessage="Email is required" ForeColor="Red" Display="Dynamic" /><br />

    <asp:Label ID="lblPassword" runat="server" Text="Password" AssociatedControlID="txtPassword" /><br />
    <asp:TextBox ID="txtPassword" runat="server" TextMode="Password" /><br />
    <asp:RequiredFieldValidator ID="rfvPassword" runat="server" ControlToValidate="txtPassword"
        ErrorMessage="Password is required" ForeColor="Red" Display="Dynamic" /><br /><br />

    <asp:Button ID="btnLogin" runat="server" Text="Login" OnClick="btnLogin_Click" /><br /><br />

    <asp:Label ID="lblMessage" runat="server" ForeColor="Red" />
</asp:Content>
