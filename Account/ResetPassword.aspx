<%@ Page Title="Reset password" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="ResetPassword.aspx.cs" Inherits="LearningHub.Account.ResetPassword" %>
<asp:Content ID="HeadReset" ContentPlaceHolderID="HeadContent" runat="server">
    <link href="../Content/Account.css" rel="stylesheet" />
</asp:Content>
<asp:Content ID="BodyReset" ContentPlaceHolderID="MainContent" runat="server">
    <section class="auth-layout" aria-labelledby="reset-title">
        <aside class="auth-story">
            <span class="public-eyebrow">Account help</span>
            <h1>Choose a new password.</h1>
            <p>Enter the six-digit code from the email we sent you, then your new password.</p>
        </aside>
        <div class="auth-card">
            <h2 id="reset-title">Reset your password</h2>
            <asp:Panel ID="pnlSent" runat="server" Visible="false" CssClass="form-success" role="status">
                If an account uses this email address, we have sent it a six-digit code. It expires after 10 minutes.
            </asp:Panel>
            <asp:Label ID="lblMessage" runat="server" Visible="false" CssClass="form-error" role="alert" />
            <asp:ValidationSummary runat="server" ValidationGroup="Reset" CssClass="validation-summary" HeaderText="Please check the following:" role="alert" />
            <asp:Panel ID="pnlForm" runat="server" DefaultButton="btnReset">
                <div class="form-field">
                    <asp:Label runat="server" Text="Email address" AssociatedControlID="txtEmail" />
                    <asp:TextBox ID="txtEmail" runat="server" TextMode="Email" MaxLength="150" autocomplete="email" />
                    <asp:RequiredFieldValidator runat="server" ControlToValidate="txtEmail" ErrorMessage="Enter your email address." ValidationGroup="Reset" CssClass="field-error" Display="Dynamic" />
                </div>
                <div class="form-field">
                    <asp:Label runat="server" Text="Six-digit code" AssociatedControlID="txtCode" />
                    <asp:TextBox ID="txtCode" runat="server" MaxLength="6" autocomplete="one-time-code" inputmode="numeric" pattern="[0-9]{6}" placeholder="000000" />
                    <asp:RequiredFieldValidator runat="server" ControlToValidate="txtCode" ErrorMessage="Enter the six-digit code." ValidationGroup="Reset" CssClass="field-error" Display="Dynamic" />
                    <asp:RegularExpressionValidator runat="server" ControlToValidate="txtCode" ValidationExpression="^[0-9]{6}$" ErrorMessage="The code must contain exactly six digits." ValidationGroup="Reset" CssClass="field-error" Display="Dynamic" />
                </div>
                <div class="form-field">
                    <asp:Label runat="server" Text="New password" AssociatedControlID="txtNewPassword" />
                    <asp:TextBox ID="txtNewPassword" runat="server" TextMode="Password" MaxLength="128" autocomplete="new-password" />
                    <p class="field-hint">Use 10–128 characters, with uppercase and lowercase letters, a number and a symbol.</p>
                    <asp:RequiredFieldValidator runat="server" ControlToValidate="txtNewPassword" ErrorMessage="Enter a new password." ValidationGroup="Reset" CssClass="field-error" Display="Dynamic" />
                    <asp:RegularExpressionValidator runat="server" ControlToValidate="txtNewPassword" ValidationGroup="Reset" CssClass="field-error" Display="Dynamic"
                        ValidationExpression="^(?=[\s\S]*[A-Z])(?=[\s\S]*[a-z])(?=[\s\S]*[0-9])(?=[\s\S]*[^a-zA-Z0-9\s])[\s\S]{10,128}$"
                        ErrorMessage="Your new password must meet all the requirements." />
                </div>
                <div class="form-field">
                    <asp:Label runat="server" Text="Confirm new password" AssociatedControlID="txtConfirmPassword" />
                    <asp:TextBox ID="txtConfirmPassword" runat="server" TextMode="Password" MaxLength="128" autocomplete="new-password" />
                    <asp:RequiredFieldValidator runat="server" ControlToValidate="txtConfirmPassword" ErrorMessage="Confirm your new password." ValidationGroup="Reset" CssClass="field-error" Display="Dynamic" />
                    <asp:CompareValidator runat="server" ControlToValidate="txtConfirmPassword" ControlToCompare="txtNewPassword" ErrorMessage="The new passwords do not match." ValidationGroup="Reset" CssClass="field-error" Display="Dynamic" />
                </div>
                <asp:Button ID="btnReset" runat="server" Text="Save new password" CssClass="public-button auth-button" ValidationGroup="Reset" OnClick="btnReset_Click" />
            </asp:Panel>
            <p class="auth-switch"><asp:HyperLink runat="server" NavigateUrl="~/Account/ForgotPassword.aspx">Send a new code</asp:HyperLink> &middot;
                <asp:HyperLink runat="server" NavigateUrl="~/Account/Login.aspx">Return to sign in</asp:HyperLink></p>
        </div>
    </section>
</asp:Content>
