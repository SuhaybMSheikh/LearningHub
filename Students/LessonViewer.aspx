<%@ Page Title="Lesson Viewer" Language="C#" MasterPageFile="~/Site.Master" AutoEventWireup="true" CodeFile="LessonViewer.aspx.cs" Inherits="LearningHub.Students.LessonViewer" %>

<asp:Content ID="LessonHead" ContentPlaceHolderID="HeadContent" runat="server"><link href="../Content/Admin.css" rel="stylesheet" /></asp:Content>
<asp:Content ID="LessonViewerContent" ContentPlaceHolderID="MainContent" runat="server">
    <section class="app-page">
    <p class="public-eyebrow">Learn at your pace</p>
    <h1>Lesson Viewer</h1>

    <asp:Panel ID="pnlLessonList" runat="server" Visible="false">
        <p>Choose a lesson to read:</p>
        <asp:GridView ID="gvLessons" runat="server" AutoGenerateColumns="false">
            <Columns>
                <%-- TemplateField + <%#: so the title is HTML-encoded (HyperLinkField does not encode its text). --%>
                <asp:TemplateField HeaderText="Lesson"><ItemTemplate>
                    <asp:HyperLink runat="server" NavigateUrl='<%# "~/Students/LessonViewer.aspx?LessonID=" + Eval("ResourceID") %>' Text='<%#: Eval("Title") %>' />
                </ItemTemplate></asp:TemplateField>
            </Columns>
        </asp:GridView>
    </asp:Panel>

    <asp:Panel ID="pnlLesson" runat="server" Visible="false">
        <h3><asp:Literal ID="litTitle" runat="server" Mode="Encode" /></h3>
        <p style="white-space: pre-wrap"><asp:Literal ID="litContent" runat="server" Mode="Encode" /></p>
        <asp:Literal ID="litSections" runat="server" />
        <p><strong>Progress:</strong> <asp:Label ID="lblProgress" runat="server" /></p>
        <p><asp:Button ID="btnComplete" runat="server" Text="Mark lesson complete" OnClick="btnComplete_Click" /></p>
        <p><asp:HyperLink ID="hlQuiz" runat="server" Visible="false">Take this lesson's quiz</asp:HyperLink></p>
        <p><asp:HyperLink ID="hlDiscussion" runat="server">Discuss this lesson</asp:HyperLink></p>
    </asp:Panel>

    <asp:Label ID="lblMessage" runat="server" />
    <p><a href="Dashboard.aspx">Back to Student Dashboard</a></p>
    </section>
</asp:Content>
