<%@ Page Title="My Profile" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Profile.aspx.cs" Inherits="LearningHub.Account.StudentProfile" %>

<asp:Content ID="BodyProfile" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
        <p class="public-eyebrow">Your account</p>
        <h1>My Profile</h1>
        <asp:Label ID="lblMessage" runat="server" role="status" />
        <p>Role: <strong><asp:Label ID="lblRole" runat="server" /></strong><br />
           Email status: <strong><asp:Label ID="lblEmailStatus" runat="server" /></strong><br />
           Joined: <asp:Label ID="lblJoined" runat="server" /></p>
        <p><asp:Label runat="server" AssociatedControlID="txtFullName" Text="Full name" /><br />
            <asp:TextBox ID="txtFullName" runat="server" MaxLength="100" Width="300" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="txtFullName"
                ValidationGroup="Profile" ErrorMessage="Enter your name." Display="Dynamic" /></p>
        <p><asp:Label runat="server" AssociatedControlID="txtEmail" Text="Email" /><br />
            <asp:TextBox ID="txtEmail" runat="server" TextMode="Email" MaxLength="150" Width="300" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="txtEmail"
                ValidationGroup="Profile" ErrorMessage="Enter your email." Display="Dynamic" /></p>
        <p><asp:Button ID="btnSave" runat="server" Text="Save profile" ValidationGroup="Profile" OnClick="btnSave_Click" /></p>
        <p><asp:HyperLink runat="server" NavigateUrl="~/Account/MyProgress.aspx">View my progress</asp:HyperLink></p>
    </section>
</asp:Content>
