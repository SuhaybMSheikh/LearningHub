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
            <p>Choose True or False for every statement.</p>
            <asp:Repeater ID="rptQuestions" runat="server">
                <ItemTemplate>
                    <fieldset>
                        <legend><%#: Eval("QuestionText") %></legend>
                        <asp:RadioButtonList ID="rblAnswer" runat="server" RepeatDirection="Horizontal">
                            <asp:ListItem Text="True" Value="True" />
                            <asp:ListItem Text="False" Value="False" />
                        </asp:RadioButtonList>
                    </fieldset>
                </ItemTemplate>
            </asp:Repeater>
            <p><asp:Button ID="btnSubmit" runat="server" Text="Submit answers" OnClick="btnSubmit_Click" /></p>
        </asp:Panel>
        <p><asp:HyperLink runat="server" NavigateUrl="~/Students/QuizResult.aspx">My quiz results</asp:HyperLink></p>
    </section>
</asp:Content>
