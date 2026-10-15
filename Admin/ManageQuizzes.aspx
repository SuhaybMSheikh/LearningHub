<%@ Page Title="Manage Quizzes" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="ManageQuizzes.aspx.cs" Inherits="LearningHub.Admin.ManageQuizzes" %>

<asp:Content ID="BodyManageQuizzes" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
        <p class="public-eyebrow">Admin workspace</p>
        <h1>Manage Quizzes</h1>
        <p>Each lesson has one true/false quiz. Add a quiz, then add its questions.</p>
        <p><asp:HyperLink runat="server" NavigateUrl="~/Admin/ManageResources.aspx">Back to lessons</asp:HyperLink></p>

        <h2>Quizzes</h2>
        <asp:Label ID="lblQuizMessage" runat="server" role="status" />
        <asp:ValidationSummary runat="server" ValidationGroup="Quiz" />
        <p><asp:Label runat="server" AssociatedControlID="ddlLesson" Text="Lesson" /><br />
            <asp:DropDownList ID="ddlLesson" runat="server" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="ddlLesson" InitialValue="" ValidationGroup="Quiz" ErrorMessage="Choose a lesson." Display="Dynamic" /></p>
        <p><asp:Label runat="server" AssociatedControlID="txtQuizTitle" Text="Quiz title" /><br />
            <asp:TextBox ID="txtQuizTitle" runat="server" MaxLength="150" Width="400" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="txtQuizTitle" ValidationGroup="Quiz" ErrorMessage="Enter a quiz title." Display="Dynamic" /></p>
        <p><asp:Button ID="btnSaveQuiz" runat="server" Text="Add quiz" ValidationGroup="Quiz" OnClick="btnSaveQuiz_Click" />
            <asp:Button ID="btnClearQuiz" runat="server" Text="Clear" CausesValidation="false" OnClick="btnClearQuiz_Click" /></p>
        <asp:GridView ID="gvQuizzes" runat="server" AutoGenerateColumns="false" DataKeyNames="AssessmentID"
            EmptyDataText="No quizzes yet." OnSelectedIndexChanged="gvQuizzes_SelectedIndexChanged" OnRowDeleting="gvQuizzes_RowDeleting">
            <Columns>
                <asp:BoundField DataField="Title" HeaderText="Quiz" HtmlEncode="true" />
                <asp:BoundField DataField="LessonTitle" HeaderText="Lesson" HtmlEncode="true" />
                <asp:BoundField DataField="QuestionCount" HeaderText="Questions" />
                <asp:CommandField ShowSelectButton="true" SelectText="Edit" ShowDeleteButton="true" DeleteText="Delete" />
            </Columns>
        </asp:GridView>

        <h2>Questions</h2>
        <asp:Label ID="lblQuestionMessage" runat="server" role="status" />
        <asp:ValidationSummary runat="server" ValidationGroup="Question" />
        <p><asp:Label runat="server" AssociatedControlID="ddlQuestionQuiz" Text="Quiz" /><br />
            <asp:DropDownList ID="ddlQuestionQuiz" runat="server" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="ddlQuestionQuiz" InitialValue="" ValidationGroup="Question" ErrorMessage="Choose a quiz." Display="Dynamic" /></p>
        <p><asp:Label runat="server" AssociatedControlID="txtQuestion" Text="True/false statement" /><br />
            <asp:TextBox ID="txtQuestion" runat="server" MaxLength="500" Width="600" />
            <asp:RequiredFieldValidator runat="server" ControlToValidate="txtQuestion" ValidationGroup="Question" ErrorMessage="Enter a question." Display="Dynamic" /></p>
        <p><asp:Label runat="server" AssociatedControlID="ddlCorrectAnswer" Text="Correct answer" /><br />
            <asp:DropDownList ID="ddlCorrectAnswer" runat="server">
                <asp:ListItem Text="Choose an answer" Value="" />
                <asp:ListItem Text="True" Value="True" />
                <asp:ListItem Text="False" Value="False" />
            </asp:DropDownList>
            <asp:RequiredFieldValidator runat="server" ControlToValidate="ddlCorrectAnswer" InitialValue="" ValidationGroup="Question" ErrorMessage="Choose the correct answer." Display="Dynamic" /></p>
        <p><asp:Button ID="btnSaveQuestion" runat="server" Text="Add question" ValidationGroup="Question" OnClick="btnSaveQuestion_Click" />
            <asp:Button ID="btnClearQuestion" runat="server" Text="Clear" CausesValidation="false" OnClick="btnClearQuestion_Click" /></p>
        <asp:GridView ID="gvQuestions" runat="server" AutoGenerateColumns="false" DataKeyNames="QuestionID"
            EmptyDataText="No questions yet." OnSelectedIndexChanged="gvQuestions_SelectedIndexChanged" OnRowDeleting="gvQuestions_RowDeleting">
            <Columns>
                <asp:BoundField DataField="QuizTitle" HeaderText="Quiz" HtmlEncode="true" />
                <asp:BoundField DataField="QuestionText" HeaderText="Statement" HtmlEncode="true" />
                <asp:BoundField DataField="CorrectAnswer" HeaderText="Answer" HtmlEncode="true" />
                <asp:CommandField ShowSelectButton="true" SelectText="Edit" ShowDeleteButton="true" DeleteText="Delete" />
            </Columns>
        </asp:GridView>
    </section>
</asp:Content>
