<%@ Page Title="Quizzes" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="Quiz.aspx.cs" Inherits="LearningHub.Students.Quiz" %>

<asp:Content ID="QuizContent" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
        <p class="public-eyebrow">Check your understanding</p>
        <h1>Quizzes</h1>
        <asp:Label ID="lblMessage" runat="server" role="alert" />
        <asp:Panel ID="pnlQuizList" runat="server" Visible="false">
            <p>Choose a lesson quiz:</p>
            <asp:GridView ID="gvQuizzes" runat="server" AutoGenerateColumns="false" EmptyDataText="No quizzes are available yet.">
                <Columns>
                    <asp:BoundField DataField="LessonTitle" HeaderText="Lesson" HtmlEncode="true" />
                    <asp:BoundField DataField="Title" HeaderText="Quiz" HtmlEncode="true" />
                    <asp:HyperLinkField Text="Start quiz" DataNavigateUrlFields="AssessmentID"
                        DataNavigateUrlFormatString="~/Students/Quiz.aspx?QuizID={0}" />
                </Columns>
            </asp:GridView>
        </asp:Panel>
        <asp:Panel ID="pnlQuiz" runat="server" Visible="false">
            <h2><asp:Literal ID="litQuizTitle" runat="server" Mode="Encode" /></h2>
            <p>Lesson: <asp:Literal ID="litLessonTitle" runat="server" Mode="Encode" /></p>
            <p>Answer every question. Short answers ignore letter case and surrounding spaces.</p>
            <asp:Repeater ID="rptQuestions" runat="server" OnItemDataBound="rptQuestions_ItemDataBound">
                <ItemTemplate>
                    <fieldset>
                        <legend><%#: Eval("QuestionText") %></legend>
                        <asp:RadioButtonList ID="rblAnswer" runat="server" />
                        <asp:Label ID="lblShortAnswer" runat="server" AssociatedControlID="txtAnswer" Text="Your answer" Visible="false" />
                        <asp:TextBox ID="txtAnswer" runat="server" MaxLength="500" Visible="false" />
                    </fieldset>
                </ItemTemplate>
            </asp:Repeater>
            <p><asp:Button ID="btnSubmit" runat="server" Text="Submit answers" OnClick="btnSubmit_Click" /></p>
        </asp:Panel>
        <p><asp:HyperLink runat="server" NavigateUrl="~/Students/QuizResult.aspx">My quiz results</asp:HyperLink></p>
    </section>
</asp:Content>
