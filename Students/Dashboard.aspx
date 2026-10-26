<%@ Page Title="Student dashboard" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Dashboard.aspx.cs" Inherits="LearningHub.Students.Dashboard" %>
<asp:Content ID="HeadDashboard" ContentPlaceHolderID="HeadContent" runat="server">
    <link href="../Content/Account.css" rel="stylesheet" />
</asp:Content>
<asp:Content ID="BodyDashboard" ContentPlaceHolderID="MainContent" runat="server">
    <section class="dashboard-shell">
        <asp:PlaceHolder ID="pnlDashboard" runat="server">
            <div class="dashboard-heading dashboard-heading-button" role="button" tabindex="0" title="View my profile"
                onclick="document.getElementById('<%= lbOpenProfile.ClientID %>').click();"
                onkeydown="if (event.key === 'Enter' || event.key === ' ') { event.preventDefault(); document.getElementById('<%= lbOpenProfile.ClientID %>').click(); }">
                <span class="public-eyebrow">STUDENT DASHBOARD</span>
                <h1>Welcome, <%: LearningHub.AuthHelper.GetCurrentUserName(Session) %>.</h1>
                <p>Your progress so far, followed by the places to continue learning. Select this card to view your profile.</p>
            </div>
            <asp:LinkButton ID="lbOpenProfile" runat="server" CausesValidation="false" Style="display:none" TabIndex="-1" OnClick="lbOpenProfile_Click">Profile</asp:LinkButton>
            <ul>
                <li>Lessons completed: <strong><asp:Label ID="lblCompleted" runat="server" /></strong></li>
                <li>Quizzes taken: <strong><asp:Label ID="lblQuizzes" runat="server" /></strong></li>
                <li>Average quiz score: <strong><asp:Label ID="lblAverage" runat="server" /></strong></li>
                <li>Saved meal plans: <strong><asp:Label ID="lblPlans" runat="server" /></strong></li>
            </ul>
            <div class="dashboard-grid">
                <asp:HyperLink runat="server" NavigateUrl="~/Public/Browse.aspx" CssClass="dashboard-card"><span class="card-number">01</span><h2>Browse lessons &rarr;</h2><p>Discover something new and continue learning.</p></asp:HyperLink>
                <asp:HyperLink runat="server" NavigateUrl="~/Students/Quiz.aspx" CssClass="dashboard-card"><span class="card-number">02</span><h2>Quizzes &rarr;</h2><p>Put what you have learned into practice.</p></asp:HyperLink>
                <asp:HyperLink runat="server" NavigateUrl="~/Students/Discussion.aspx" CssClass="dashboard-card"><span class="card-number">03</span><h2>Discussions &rarr;</h2><p>Ask questions and exchange ideas.</p></asp:HyperLink>
                <asp:HyperLink runat="server" NavigateUrl="~/Students/MealBuilder.aspx" CssClass="dashboard-card"><span class="card-number">04</span><h2>Meal Builder &rarr;</h2><p>Build a plate and save your nutrition plan.</p></asp:HyperLink>
            </div>
            <h2 id="lessons">My lessons</h2>
            <asp:GridView ID="gvEnrollments" runat="server" AutoGenerateColumns="false" EmptyDataText="No lessons marked complete yet.">
                <Columns>
                    <asp:BoundField DataField="Title" HeaderText="Lesson" HtmlEncode="true" />
                    <asp:BoundField DataField="ProgressStatus" HeaderText="Progress" HtmlEncode="true" />
                    <asp:HyperLinkField Text="Read" DataNavigateUrlFields="ResourceID"
                        DataNavigateUrlFormatString="~/Students/LessonViewer.aspx?LessonID={0}" />
                </Columns>
            </asp:GridView>
            <h2>Recent quizzes</h2>
            <asp:GridView ID="gvQuizzes" runat="server" AutoGenerateColumns="false" EmptyDataText="No quizzes taken yet.">
                <Columns>
                    <asp:BoundField DataField="Title" HeaderText="Quiz" HtmlEncode="true" />
                    <asp:BoundField DataField="Score" HeaderText="Score (%)" />
                    <asp:HyperLinkField Text="Result" DataNavigateUrlFields="SubmissionID"
                        DataNavigateUrlFormatString="~/Students/QuizResult.aspx?SubmissionID={0}" />
                </Columns>
            </asp:GridView>
            <h2>Recent meal plans</h2>
            <asp:GridView ID="gvRecentPlans" runat="server" AutoGenerateColumns="false" EmptyDataText="No meal plans saved yet.">
                <Columns>
                    <asp:BoundField DataField="PlanName" HeaderText="Plan" HtmlEncode="true" />
                    <asp:BoundField DataField="DateCreated" HeaderText="Saved" DataFormatString="{0:yyyy-MM-dd}" HtmlEncode="false" />
                    <asp:HyperLinkField Text="View" DataNavigateUrlFields="MealPlanID"
                        DataNavigateUrlFormatString="~/Students/MealPlanDetail.aspx?MealPlanID={0}" />
                </Columns>
            </asp:GridView>
        </asp:PlaceHolder>

        <asp:Panel ID="pnlProfile" runat="server" Visible="false" CssClass="app-page">
            <p><asp:LinkButton ID="lbBack" runat="server" CausesValidation="false" OnClick="lbBack_Click">&larr; Back to dashboard</asp:LinkButton></p>
            <p class="public-eyebrow">Your account</p>
            <h1>My Profile</h1>
            <asp:Label ID="lblMessage" runat="server" role="status" />
            <p>Role: <strong><asp:Label ID="lblRole" runat="server" /></strong><br />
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
        </asp:Panel>
    </section>
</asp:Content>