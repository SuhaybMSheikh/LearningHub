<%@ Page Title="Register" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Register.aspx.cs" Inherits="LearningHub.Account.Register" %>

<asp:Content ID="HeadRegister" ContentPlaceHolderID="HeadContent" runat="server">
</asp:Content>

<asp:Content ID="BodyRegister" ContentPlaceHolderID="MainContent" runat="server">
    <!-- Owner: Member B -->
    <h2>Register</h2>

    <asp:Label ID="lblFullName" runat="server" Text="Full Name" AssociatedControlID="txtFullName" /><br />
    <asp:TextBox ID="txtFullName" runat="server" /><br />
    <asp:RequiredFieldValidator ID="rfvFullName" runat="server" ControlToValidate="txtFullName"
        ErrorMessage="Full name is required" ForeColor="Red" Display="Dynamic" /><br />

    <asp:Label ID="lblEmail" runat="server" Text="Email" AssociatedControlID="txtEmail" /><br />
    <asp:TextBox ID="txtEmail" runat="server" TextMode="Email" /><br />
    <asp:RequiredFieldValidator ID="rfvEmail" runat="server" ControlToValidate="txtEmail"
        ErrorMessage="Email is required" ForeColor="Red" Display="Dynamic" />
    <asp:RegularExpressionValidator ID="revEmail" runat="server" ControlToValidate="txtEmail"
        ValidationExpression="^[^\s@]+@[^\s@]+\.[^\s@]+$" ErrorMessage="Enter a valid email"
        ForeColor="Red" Display="Dynamic" /><br />

    <asp:Label ID="lblPassword" runat="server" Text="Password" AssociatedControlID="txtPassword" /><br />
    <asp:TextBox ID="txtPassword" runat="server" TextMode="Password" /><br />

    <asp:Label ID="lblConfirmPassword" runat="server" Text="Confirm Password" AssociatedControlID="txtConfirmPassword" /><br />
    <asp:TextBox ID="txtConfirmPassword" runat="server" TextMode="Password" /><br />
    <asp:CompareValidator ID="cvPassword" runat="server" ControlToValidate="txtConfirmPassword"
        ControlToCompare="txtPassword" ErrorMessage="Passwords do not match" ForeColor="Red" Display="Dynamic" /><br /><br />

    <asp:Button ID="btnRegister" runat="server" Text="Register" OnClick="btnRegister_Click" /><br /><br />

    <asp:Label ID="lblMessage" runat="server" />
</asp:Content>
