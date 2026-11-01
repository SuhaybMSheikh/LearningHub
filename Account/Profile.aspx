<%@ Page Title="My Profile" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Profile.aspx.cs" Inherits="LearningHub.Account.StudentProfile" %>

<asp:Content ID="BodyProfile" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
        <p class="public-eyebrow">Your account</p>
        <h1>My Profile</h1>
        <asp:Label ID="lblMessage" runat="server" role="status" />
        <!-- The email is the sign-in name and was verified at registration, so it is shown but cannot be changed. -->
        <p>Email: <strong><asp:Label ID="lblEmail" runat="server" /></strong><br />
           Role: <strong><asp:Label ID="lblRole" runat="server" /></strong><br />
           Email status: <strong><asp:Label ID="lblEmailStatus" runat="server" /></strong><br />
           Joined: <asp:Label ID="lblJoined" runat="server" /></p>
        <p><asp:Label runat="server" AssociatedControlID="txtFullName" Text="Full name" /><br />
            <asp:TextBox ID="txtFullName" runat="server" MaxLength="100" Width="300" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="txtFullName"
                ValidationGroup="Profile" ErrorMessage="Enter your name." Display="Dynamic" /></p>
        <p><asp:Button ID="btnSave" runat="server" Text="Save name" ValidationGroup="Profile" OnClick="btnSave_Click" /></p>

        <h2>Change password</h2>
        <asp:Label ID="lblPasswordMessage" runat="server" role="status" />
        <p><asp:Label runat="server" AssociatedControlID="txtCurrentPassword" Text="Current password" /><br />
            <asp:TextBox ID="txtCurrentPassword" runat="server" TextMode="Password" MaxLength="128" Width="300" autocomplete="current-password" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="txtCurrentPassword"
                ValidationGroup="Password" ErrorMessage="Enter your current password." Display="Dynamic" /></p>
        <p><asp:Label runat="server" AssociatedControlID="txtNewPassword" Text="New password" /><br />
            <asp:TextBox ID="txtNewPassword" runat="server" TextMode="Password" MaxLength="128" Width="300" autocomplete="new-password" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="txtNewPassword"
                ValidationGroup="Password" ErrorMessage="Enter a new password." Display="Dynamic" />
            <asp:RegularExpressionValidator runat="server" ControlToValidate="txtNewPassword" ValidationGroup="Password" Display="Dynamic"
                ValidationExpression="^(?=[\s\S]*[A-Z])(?=[\s\S]*[a-z])(?=[\s\S]*[0-9])(?=[\s\S]*[^a-zA-Z0-9\s])[\s\S]{10,128}$"
                ErrorMessage="Use 10-128 characters, with uppercase and lowercase letters, a number and a symbol." /></p>
        <p><asp:Label runat="server" AssociatedControlID="txtConfirmPassword" Text="Confirm new password" /><br />
            <asp:TextBox ID="txtConfirmPassword" runat="server" TextMode="Password" MaxLength="128" Width="300" autocomplete="new-password" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="txtConfirmPassword"
                ValidationGroup="Password" ErrorMessage="Confirm your new password." Display="Dynamic" />
            <asp:CompareValidator runat="server" ControlToValidate="txtConfirmPassword" ControlToCompare="txtNewPassword"
                ValidationGroup="Password" ErrorMessage="The new passwords do not match." Display="Dynamic" /></p>
        <p><asp:Button ID="btnChangePassword" runat="server" Text="Change password" ValidationGroup="Password" OnClick="btnChangePassword_Click" /></p>
    </section>
</asp:Content>
