<%@ Page Title="Sign in" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Login.aspx.cs" Inherits="LearningHub.Account.Login" %>
<asp:Content ID="HeadLogin" ContentPlaceHolderID="HeadContent" runat="server">
    <link href="../Content/Account.css" rel="stylesheet" />
    <script src="../Scripts/account.js" defer="defer"></script>
</asp:Content>
<asp:Content ID="BodyLogin" ContentPlaceHolderID="MainContent" runat="server">
    <section class="auth-layout" aria-labelledby="login-title">
        <aside class="auth-story">
            <span class="eyebrow">YOUR LEARNING SPACE</span>
            <h1>A little curiosity.<br />A world of possibility.</h1>
            <p>Pick up where you left off. Explore resources, build your skills and learn together.</p>
            <div class="learning-art" aria-hidden="true"><span class="art-orbit"></span><span class="art-book book-one"></span><span class="art-book book-two"></span><span class="art-book book-three"></span><span class="art-star">✦</span></div>
            <div class="story-bottom"><span class="story-dot"></span> One place to learn. Your own pace.</div>
        </aside>
        <div class="auth-card">
            <span class="eyebrow">WELCOME BACK</span>
            <h2 id="login-title">Sign in to LearningHub</h2>
            <p class="auth-intro">Your next step starts here.</p>
            <asp:Panel ID="pnlRegistered" runat="server" Visible="false" CssClass="form-success" role="status">Your student account is ready. Sign in to get started.</asp:Panel>
            <asp:Label ID="lblMessage" runat="server" Visible="false" CssClass="form-error" role="alert" />
            <asp:ValidationSummary ID="vsLogin" runat="server" ValidationGroup="Login" CssClass="validation-summary" HeaderText="Please check the following:" role="alert" />
            <asp:Panel ID="pnlLogin" runat="server" DefaultButton="btnLogin">
                <div class="form-field">
                    <asp:Label ID="lblEmail" runat="server" Text="Email address" AssociatedControlID="txtEmail" />
                    <asp:TextBox ID="txtEmail" ClientIDMode="Static" runat="server" TextMode="Email" MaxLength="150" autocomplete="username" placeholder="you@example.com" />
                    <asp:RequiredFieldValidator ID="rfvEmail" runat="server" ControlToValidate="txtEmail" ErrorMessage="Enter your email address." ValidationGroup="Login" CssClass="field-error" Display="Dynamic" SetFocusOnError="true" />
                    <asp:RegularExpressionValidator ID="revEmail" runat="server" ControlToValidate="txtEmail" ValidationExpression="^[^\s@]+@[^\s@]+\.[^\s@]+$" ErrorMessage="Enter a valid email address." ValidationGroup="Login" CssClass="field-error" Display="Dynamic" />
                </div>
                <div class="form-field">
                    <asp:Label ID="lblPassword" runat="server" Text="Password" AssociatedControlID="txtPassword" />
                    <div class="password-wrap">
                        <asp:TextBox ID="txtPassword" ClientIDMode="Static" runat="server" TextMode="Password" MaxLength="128" autocomplete="current-password" />
                        <button type="button" class="password-toggle" data-password-toggle="txtPassword" aria-controls="txtPassword" aria-pressed="false" aria-label="Show password">Show</button>
                    </div>
                    <asp:RequiredFieldValidator ID="rfvPassword" runat="server" ControlToValidate="txtPassword" ErrorMessage="Enter your password." ValidationGroup="Login" CssClass="field-error" Display="Dynamic" SetFocusOnError="true" />
                </div>
                <asp:Button ID="btnLogin" runat="server" Text="Sign in" CssClass="auth-button" OnClick="btnLogin_Click" ValidationGroup="Login" />
            </asp:Panel>
            <p class="auth-switch">New to LearningHub? <asp:HyperLink runat="server" NavigateUrl="~/Account/Register.aspx">Create a student account</asp:HyperLink></p>
            <div class="admin-note"><strong>Signing in as an administrator?</strong><p>Use the credentials provided to you. We will take you straight to your admin dashboard.</p></div>
        </div>
    </section>
</asp:Content>
