<%@ Page Title="Quiz Results" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="QuizResult.aspx.cs" Inherits="LearningHub.Students.QuizResult" %>

<asp:Content ID="QuizResultContent" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
        <p class="public-eyebrow">See how you did</p>
        <h1>My Quiz Results</h1>
        <asp:Label ID="lblMessage" runat="server" />
        <asp:Panel ID="pnlResult" runat="server" Visible="false">
            <h2><asp:Literal ID="litQuizTitle" runat="server" Mode="Encode" /></h2>
            <p>Lesson: <asp:Literal ID="litLessonTitle" runat="server" Mode="Encode" /></p>
            <p>Saved score: <strong><asp:Label ID="lblScore" runat="server" /></strong></p>
            <p>Submitted: <asp:Label ID="lblDate" runat="server" /></p>
        </asp:Panel>
        <asp:GridView ID="gvResults" runat="server" AutoGenerateColumns="false" EmptyDataText="You have no saved quiz results yet.">
            <Columns>
                <asp:BoundField DataField="DateSubmitted" HeaderText="Date" DataFormatString="{0:yyyy-MM-dd HH:mm}" HtmlEncode="false" />
                <asp:BoundField DataField="LessonTitle" HeaderText="Lesson" HtmlEncode="true" />
                <asp:BoundField DataField="QuizTitle" HeaderText="Quiz" HtmlEncode="true" />
                <asp:BoundField DataField="Score" HeaderText="Score (%)" />
                <asp:HyperLinkField Text="View" DataNavigateUrlFields="SubmissionID"
                    DataNavigateUrlFormatString="~/Students/QuizResult.aspx?SubmissionID={0}" />
            </Columns>
        </asp:GridView>
        <p><asp:HyperLink runat="server" NavigateUrl="~/Students/Quiz.aspx">Take another quiz</asp:HyperLink></p>
    </section>
</asp:Content>
