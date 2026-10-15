<%@ Page Title="Quiz editor" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="AddQuiz.aspx.cs" Inherits="LearningHub.Admin.AddQuiz" %>
<asp:Content ID="Head" ContentPlaceHolderID="HeadContent" runat="server"><link href="../Content/Admin.css?v=5" rel="stylesheet" /></asp:Content>
<asp:Content ID="Body" ContentPlaceHolderID="MainContent" runat="server">
<section class="app-page admin-workspace">
    <a href="ManageResources.aspx">&larr; Lessons / Topics</a>
    <p class="public-eyebrow">QUIZ STUDIO</p>
    <h1><asp:Literal ID="litHeading" runat="server" Text="Add Quiz" /></h1>
    <p>Create questions below. Each question carries equal marks. Short answers are matched ignoring letter case and surrounding spaces.</p>
    <p><asp:Label runat="server" AssociatedControlID="txtTitle" Text="Quiz title" /><br /><asp:TextBox ID="txtTitle" runat="server" MaxLength="150" /></p>
    <p><asp:Label runat="server" AssociatedControlID="ddlLesson" Text="Choose a lesson" /><br /><asp:DropDownList ID="ddlLesson" runat="server" /></p>
    <h2>Questions</h2>
    <p>Add up to 100 questions. Multiple choice questions support 2–6 options with one correct answer.</p>
    <div id="quiz-questions"></div>
    <button type="button" id="add-question">+ Add question</button>
    <input type="hidden" name="questionOrder" id="question-order" />
    <p id="question-count" aria-live="polite"></p>
    <asp:Label ID="lblMessage" runat="server" role="alert" tabindex="-1" />
    <p><asp:Button ID="btnSave" runat="server" Text="Save quiz" OnClick="btnSave_Click" />
    <asp:Button ID="btnDelete" runat="server" Text="Delete quiz" Visible="false" CausesValidation="false" OnClick="btnDelete_Click" OnClientClick="return confirm('Delete this quiz? It will no longer be available to students. Existing results will be retained.');" />
    <a href="ManageResources.aspx">Cancel</a></p>
    <script type="application/json" id="question-data"><asp:Literal ID="litQuestions" runat="server" /></script>
    <script src="../Scripts/quiz-editor.js"></script>
</section>
</asp:Content>
