<%@ Page Title="Create a student account" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Register.aspx.cs" Inherits="LearningHub.Account.Register" %>
<asp:Content ID="HeadRegister" ContentPlaceHolderID="HeadContent" runat="server">
    <link href="../Content/Account.css" rel="stylesheet" />
    <script src="../Scripts/account.js" defer="defer"></script>
</asp:Content>
<asp:Content ID="BodyRegister" ContentPlaceHolderID="MainContent" runat="server">
    <section class="auth-layout register-layout" aria-labelledby="register-title">
        <aside class="auth-story">
            <span class="eyebrow">MADE FOR CURIOUS MINDS</span>
            <h1>Your learning journey starts here.</h1>
            <p>Create your student account and make room for something new.</p>
            <ol class="story-steps"><li><span>01</span><div><strong>Find your next interest</strong><p>Explore learning resources in one place.</p></div></li><li><span>02</span><div><strong>Put knowledge into practice</strong><p>Challenge yourself with assessments.</p></div></li><li><span>03</span><div><strong>Learn with others</strong><p>Join discussions and share ideas.</p></div></li></ol>
            <div class="story-bottom"><span class="story-dot"></span> A fresh start. A new possibility.</div>
        </aside>
        <div class="auth-card">
            <span class="eyebrow">JOIN LEARNINGHUB</span>
            <h2 id="register-title">Create your student account</h2>
            <p class="auth-intro">A few details, then you are ready to learn.</p>
            <asp:Label ID="lblMessage" runat="server" Visible="false" CssClass="form-error" role="alert" />
            <asp:ValidationSummary ID="vsRegister" runat="server" ValidationGroup="Register" CssClass="validation-summary" HeaderText="Please check the following:" role="alert" />
            <asp:Panel ID="pnlRegister" runat="server" DefaultButton="btnRegister">
                <div class="form-field">
                    <asp:Label ID="lblFullName" runat="server" Text="Full name" AssociatedControlID="txtFullName" />
                    <asp:TextBox ID="txtFullName" ClientIDMode="Static" runat="server" MaxLength="100" autocomplete="name" placeholder="Your full name" />
                    <asp:RequiredFieldValidator ID="rfvFullName" runat="server" ControlToValidate="txtFullName" ErrorMessage="Enter your full name." ValidationGroup="Register" CssClass="field-error" Display="Dynamic" SetFocusOnError="true" />
                    <asp:RegularExpressionValidator ID="revFullName" runat="server" ControlToValidate="txtFullName" ValidationExpression="^.{2,100}$" ErrorMessage="Use 2–100 characters for your name." ValidationGroup="Register" CssClass="field-error" Display="Dynamic" />
                </div>
                <div class="form-field">
                    <asp:Label ID="lblEmail" runat="server" Text="Email address" AssociatedControlID="txtEmail" />
                    <asp:TextBox ID="txtEmail" ClientIDMode="Static" runat="server" TextMode="Email" MaxLength="150" autocomplete="username" placeholder="you@example.com" />
                    <asp:RequiredFieldValidator ID="rfvEmail" runat="server" ControlToValidate="txtEmail" ErrorMessage="Enter your email address." ValidationGroup="Register" CssClass="field-error" Display="Dynamic" SetFocusOnError="true" />
                    <asp:RegularExpressionValidator ID="revEmail" runat="server" ControlToValidate="txtEmail" ValidationExpression="^[^\s@]+@[^\s@]+\.[^\s@]+$" ErrorMessage="Enter a valid email address." ValidationGroup="Register" CssClass="field-error" Display="Dynamic" />
                </div>
                <div class="form-field">
                    <asp:Label ID="lblPassword" runat="server" Text="Password" AssociatedControlID="txtPassword" />
                    <div class="password-wrap">
                        <asp:TextBox ID="txtPassword" ClientIDMode="Static" runat="server" TextMode="Password" MaxLength="128" autocomplete="new-password" aria-describedby="password-help" />
                        <button type="button" class="password-toggle" data-password-toggle="txtPassword" aria-controls="txtPassword" aria-pressed="false" aria-label="Show password">Show</button>
                    </div>
                    <p id="password-help" class="field-hint">Use 10–128 characters, with uppercase and lowercase letters, a number and a symbol.</p>
                    <asp:RequiredFieldValidator ID="rfvPassword" runat="server" ControlToValidate="txtPassword" ErrorMessage="Create a password." ValidationGroup="Register" CssClass="field-error" Display="Dynamic" SetFocusOnError="true" />
                    <asp:RegularExpressionValidator ID="revPassword" runat="server" ControlToValidate="txtPassword" ValidationExpression="^(?=[\s\S]*[A-Z])(?=[\s\S]*[a-z])(?=[\s\S]*[0-9])(?=[\s\S]*[^a-zA-Z0-9\s])[\s\S]{10,128}$" ErrorMessage="Your password must meet all the requirements above." ValidationGroup="Register" CssClass="field-error" Display="Dynamic" />
                </div>
                <div class="form-field">
                    <asp:Label ID="lblConfirmPassword" runat="server" Text="Confirm password" AssociatedControlID="txtConfirmPassword" />
                    <asp:TextBox ID="txtConfirmPassword" ClientIDMode="Static" runat="server" TextMode="Password" MaxLength="128" autocomplete="new-password" />
                    <asp:RequiredFieldValidator ID="rfvConfirm" runat="server" ControlToValidate="txtConfirmPassword" ErrorMessage="Confirm your password." ValidationGroup="Register" CssClass="field-error" Display="Dynamic" SetFocusOnError="true" />
                    <asp:CompareValidator ID="cvPassword" runat="server" ControlToValidate="txtConfirmPassword" ControlToCompare="txtPassword" ErrorMessage="Your passwords do not match." ValidationGroup="Register" CssClass="field-error" Display="Dynamic" />
                </div>
                <asp:Button ID="btnRegister" runat="server" Text="Create student account" CssClass="auth-button" OnClick="btnRegister_Click" ValidationGroup="Register" />
            </asp:Panel>
            <p class="auth-switch">Already have an account? <asp:HyperLink runat="server" NavigateUrl="~/Account/Login.aspx">Sign in</asp:HyperLink></p>
            <p class="registration-note">Registration is for students. Administrator accounts are provided by your institution.</p>
        </div>
    </section>
</asp:Content>
