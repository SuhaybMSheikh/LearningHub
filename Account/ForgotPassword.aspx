<%@ Page Title="Forgot password" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="ForgotPassword.aspx.cs" Inherits="LearningHub.Account.ForgotPassword" %>
<asp:Content ID="HeadForgot" ContentPlaceHolderID="HeadContent" runat="server">
    <link href="../Content/Account.css" rel="stylesheet" />
</asp:Content>
<asp:Content ID="BodyForgot" ContentPlaceHolderID="MainContent" runat="server">
    <section class="auth-layout" aria-labelledby="forgot-title">
        <aside class="auth-story">
            <span class="public-eyebrow">Account help</span>
            <h1>Forgot your password?</h1>
            <p>Enter the email address you registered with. We will email you a six-digit code so you can choose a new password.</p>
        </aside>
        <div class="auth-card">
            <h2 id="forgot-title">Reset your password</h2>
            <p class="auth-intro">The code expires after 10 minutes.</p>
            <asp:Label ID="lblMessage" runat="server" Visible="false" CssClass="form-error" role="alert" />
            <asp:ValidationSummary runat="server" ValidationGroup="Forgot" CssClass="validation-summary" HeaderText="Please check the following:" role="alert" />
            <asp:Panel ID="pnlForm" runat="server" DefaultButton="btnSend">
                <div class="form-field">
                    <asp:Label runat="server" Text="Email address" AssociatedControlID="txtEmail" />
                    <asp:TextBox ID="txtEmail" runat="server" TextMode="Email" MaxLength="150" autocomplete="email" placeholder="you@example.com" />
                    <asp:RequiredFieldValidator runat="server" ControlToValidate="txtEmail" ErrorMessage="Enter your email address." ValidationGroup="Forgot" CssClass="field-error" Display="Dynamic" SetFocusOnError="true" />
                    <asp:RegularExpressionValidator runat="server" ControlToValidate="txtEmail" ValidationExpression="^[^\s@]+@[^\s@]+\.[^\s@]+$" ErrorMessage="Enter a valid email address." ValidationGroup="Forgot" CssClass="field-error" Display="Dynamic" />
                </div>
                <asp:Button ID="btnSend" runat="server" Text="Send code" CssClass="public-button auth-button" ValidationGroup="Forgot" OnClick="btnSend_Click" />
            </asp:Panel>
            <p class="auth-switch"><asp:HyperLink runat="server" NavigateUrl="~/Account/ResetPassword.aspx">I already have a code</asp:HyperLink> &middot;
                <asp:HyperLink runat="server" NavigateUrl="~/Account/Login.aspx">Return to sign in</asp:HyperLink></p>
        </div>
    </section>
</asp:Content>
