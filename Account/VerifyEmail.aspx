<%@ Page Title="Verify email" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="VerifyEmail.aspx.cs" Inherits="LearningHub.Account.VerifyEmail" %>
<asp:Content ID="HeadVerifyEmail" ContentPlaceHolderID="HeadContent" runat="server">
    <link href="../Content/Account.css" rel="stylesheet" />
</asp:Content>
<asp:Content ID="BodyVerifyEmail" ContentPlaceHolderID="MainContent" runat="server">
    <section class="auth-layout" aria-labelledby="verify-title">
        <aside class="auth-story">
            <span class="public-eyebrow">Email verification</span>
            <h1>Confirm your LearningHub account.</h1>
            <p>Enter the six-digit code sent to the email address you used during registration. You will sign in normally after verification.</p>
        </aside>
        <div class="auth-card">
            <h2 id="verify-title">Verify your email</h2>
            <p class="auth-intro">The code expires after 10 minutes.</p>
            <asp:Panel ID="pnlSent" runat="server" Visible="false" CssClass="form-success" role="status">
                <asp:Literal ID="litSentMessage" runat="server" Text="We sent a six-digit verification code to your email." />
            </asp:Panel>
            <asp:Label ID="lblMessage" runat="server" Visible="false" CssClass="form-error" role="alert" />
            <asp:ValidationSummary ID="vsVerify" runat="server" ValidationGroup="Verify" CssClass="validation-summary" HeaderText="Please check the following:" role="alert" />
            <asp:Panel ID="pnlVerify" runat="server" DefaultButton="btnVerify">
                <div class="form-field">
                    <asp:Label ID="lblEmail" runat="server" Text="Email address" AssociatedControlID="txtEmail" />
                    <asp:TextBox ID="txtEmail" runat="server" TextMode="Email" MaxLength="150" autocomplete="email" placeholder="you@example.com" />
                    <asp:RequiredFieldValidator ID="rfvEmail" runat="server" ControlToValidate="txtEmail" ErrorMessage="Enter your email address." ValidationGroup="Verify" CssClass="field-error" Display="Dynamic" SetFocusOnError="true" />
                    <asp:RegularExpressionValidator ID="revEmail" runat="server" ControlToValidate="txtEmail" ValidationExpression="^[^\s@]+@[^\s@]+\.[^\s@]+$" ErrorMessage="Enter a valid email address." ValidationGroup="Verify" CssClass="field-error" Display="Dynamic" />
                </div>
                <div class="form-field">
                    <asp:Label ID="lblCode" runat="server" Text="Six-digit verification code" AssociatedControlID="txtCode" />
                    <asp:TextBox ID="txtCode" runat="server" MaxLength="6" autocomplete="one-time-code" inputmode="numeric" pattern="[0-9]{6}" placeholder="000000" />
                    <asp:RequiredFieldValidator ID="rfvCode" runat="server" ControlToValidate="txtCode" ErrorMessage="Enter the six-digit code." ValidationGroup="Verify" CssClass="field-error" Display="Dynamic" SetFocusOnError="true" />
                    <asp:RegularExpressionValidator ID="revCode" runat="server" ControlToValidate="txtCode" ValidationExpression="^[0-9]{6}$" ErrorMessage="The verification code must contain exactly six digits." ValidationGroup="Verify" CssClass="field-error" Display="Dynamic" />
                </div>
                <asp:Button ID="btnVerify" runat="server" Text="Verify email" CssClass="public-button auth-button" OnClick="btnVerify_Click" ValidationGroup="Verify" />
                <asp:Button ID="btnResend" runat="server" Text="Send a new code" CssClass="public-button secondary-button auth-button" OnClick="btnResend_Click" CausesValidation="false" />
            </asp:Panel>
            <p class="auth-switch"><asp:HyperLink runat="server" NavigateUrl="~/Account/Login.aspx">Return to sign in</asp:HyperLink></p>
        </div>
    </section>
</asp:Content>
